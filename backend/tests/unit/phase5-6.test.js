const test = require('node:test');
const assert = require('node:assert/strict');
const {
    validateFacility,
    validateFacilitySlot,
    validateFacilityBooking,
    validateElevatorRegistration,
    validateVisitor,
    validateServiceRegistration,
} = require('../../src/validators/services');
const {
    validateNotification,
    validateReportFilters,
} = require('../../src/validators/notifications');
const { hasCapacity } = require('../../src/utils/facility');
const { canTransitionIncident } = require('../../src/utils/incident');
const { calculateLineAmount, canSubmitPayment } = require('../../src/utils/billing');

test('facility validation accepts positive capacity and rejects non-positive values', () => {
    assert.deepEqual(validateFacility({
        toaNhaId: 1,
        ten: 'Phòng sinh hoạt',
        sucChua: 20,
    }), []);
    assert.equal(validateFacility({
        toaNhaId: 1,
        ten: 'Phòng sinh hoạt',
        sucChua: 0,
    })[0].truong, 'sucChua');
});

test('facility slot requires a timezone-qualified increasing interval', () => {
    assert.deepEqual(validateFacilitySlot({
        batDau: '2026-12-20T09:00:00+07:00',
        ketThuc: '2026-12-20T10:00:00+07:00',
        sucChua: 10,
    }), []);
    assert.equal(validateFacilitySlot({
        batDau: '2026-12-20T09:00:00',
        ketThuc: '2026-12-20T10:00:00Z',
        sucChua: 10,
    }).length, 1);
    assert.equal(validateFacilitySlot({
        batDau: '2026-12-20T10:00:00Z',
        ketThuc: '2026-12-20T09:00:00Z',
        sucChua: 10,
    }).length, 1);
});

test('facility booking only accepts positive integer quantities', () => {
    assert.deepEqual(validateFacilityBooking({ khungGioId: 1, soLuong: 2 }), []);
    assert.equal(validateFacilityBooking({ khungGioId: 1, soLuong: 0 }).length, 1);
});

test('elevator registration validates real calendar dates and time order', () => {
    assert.deepEqual(validateElevatorRegistration({
        canHoId: 1,
        ngayChuyen: '2026-12-20',
        gioBatDau: '09:00',
        gioKetThuc: '10:00',
    }), []);
    assert.ok(validateElevatorRegistration({
        canHoId: 1,
        ngayChuyen: '2026-02-31',
        gioBatDau: '10:00',
        gioKetThuc: '09:00',
    }).length > 0);
});

test('visitor registration requires a valid future-format time range', () => {
    assert.deepEqual(validateVisitor({
        canHoId: 1,
        tenKhach: 'Khách mẫu',
        batDau: '2026-12-20T09:00:00+07:00',
        ketThuc: '2026-12-20T10:00:00+07:00',
    }), []);
    assert.ok(validateVisitor({
        canHoId: 1,
        tenKhach: 'Khách mẫu',
        batDau: '2026-02-31T09:00:00Z',
        ketThuc: '2026-12-20T08:00:00Z',
    }).length > 0);
});

test('service request requires apartment and service name', () => {
    assert.deepEqual(validateServiceRegistration({ canHoId: 1, tenDichVu: 'Sửa khóa' }), []);
    assert.equal(validateServiceRegistration({ canHoId: 0, tenDichVu: '' }).length, 2);
});

test('notification validation enforces recipient scope fields', () => {
    assert.deepEqual(validateNotification({
        tieuDe: 'Bảo trì',
        noiDung: 'Bảo trì hệ thống nước.',
        phamVi: 'TOA_NHA',
        toaNhaId: 2,
    }), []);
    assert.equal(validateNotification({
        tieuDe: 'Bảo trì',
        noiDung: 'Bảo trì hệ thống nước.',
        phamVi: 'TOA_NHA',
    })[0].truong, 'toaNhaId');
});

test('report filters validate month and building identifiers', () => {
    assert.deepEqual(validateReportFilters({ thang: '2026-12', toaNhaId: '4' }), []);
    assert.equal(validateReportFilters({ thang: '2026-13', toaNhaId: 'x' }).length, 2);
});

test('facility capacity accepts exact capacity and rejects overflow', () => {
    assert.equal(hasCapacity(8, 2, 10), true);
    assert.equal(hasCapacity(9, 2, 10), false);
    assert.equal(hasCapacity(0, 0, 10), false);
});

test('incident status transitions only allow assigned workflow steps', () => {
    assert.equal(canTransitionIncident('DA_TIEP_NHAN', 'DANG_XU_LY'), true);
    assert.equal(canTransitionIncident('DANG_XU_LY', 'DA_HOAN_TAT'), true);
    assert.equal(canTransitionIncident('MOI', 'DA_HOAN_TAT'), false);
    assert.equal(canTransitionIncident('DA_HOAN_TAT', 'DA_DONG'), false);
});

test('invoice line amounts use exact decimal half-up rounding', () => {
    assert.equal(calculateLineAmount('65.50', '7000.00'), '458500.00');
    assert.equal(calculateLineAmount('1', '1.005'), '1.01');
    assert.equal(calculateLineAmount('1', '1.004'), '1.00');
});

test('only unpaid or overdue invoices accept payment requests', () => {
    assert.equal(canSubmitPayment('CHUA_THANH_TOAN'), true);
    assert.equal(canSubmitPayment('QUA_HAN'), true);
    assert.equal(canSubmitPayment('CHO_DUYET'), false);
    assert.equal(canSubmitPayment('DA_THANH_TOAN'), false);
});
