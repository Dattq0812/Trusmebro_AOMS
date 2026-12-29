const test = require('node:test');
const assert = require('node:assert/strict');
const { weeksInMonth, feeQuantity } = require('../../src/utils/billing');
const { validateFee, validateFeeUpdate } = require('../../src/validators/billing');

test('a week belongs to the month of its Monday', () => {
    assert.equal(weeksInMonth('2026-12'), 4); // thứ Hai: 7, 14, 21, 28
    assert.equal(weeksInMonth('2026-11'), 5); // thứ Hai: 2, 9, 16, 23, 30
    assert.equal(weeksInMonth('2026-06'), 5); // mùng 1 là thứ Hai
    assert.equal(weeksInMonth('2026-02'), 4); // mùng 1 là Chủ nhật
    let mondays = 0;
    for (let month = 1; month <= 12; month += 1) {
        mondays += weeksInMonth(`2026-${String(month).padStart(2, '0')}`);
    }
    assert.equal(mondays, 52);
});

test('weekly fees multiply the monthly quantity', () => {
    assert.equal(feeQuantity({ cach_tinh: 'CO_DINH', chu_ky: 'THANG' }, '62.35', '2026-12'), 1);
    assert.equal(feeQuantity({ cach_tinh: 'THEO_M2', chu_ky: 'THANG' }, '62.35', '2026-12'), '62.35');
    assert.equal(feeQuantity({ cach_tinh: 'CO_DINH', chu_ky: 'TUAN' }, '62.35', '2026-12'), '4.00');
    assert.equal(feeQuantity({ cach_tinh: 'THEO_M2', chu_ky: 'TUAN' }, '62.35', '2026-11'), '311.75');
    const water = { cach_tinh: 'THEO_SO_LUONG', chu_ky: 'THANG' };
    assert.equal(feeQuantity({ ...water, so_luong: '12.50' }, '62.35', '2026-12'), '12.50');
    assert.equal(feeQuantity({ ...water, so_luong: null }, '62.35', '2026-12'), 0);
    assert.equal(feeQuantity({ ...water, chu_ky: 'TUAN', so_luong: '2.00' }, '62.35', '2026-12'), '8.00');
});

test('fee cycle is optional but must be THANG or TUAN', () => {
    const fee = { toaNhaId: 1, ten: 'Vệ sinh', cachTinh: 'CO_DINH', donGia: 1000 };
    assert.deepEqual(validateFee(fee), []);
    assert.deepEqual(validateFee({ ...fee, chuKy: 'TUAN' }), []);
    assert.equal(validateFee({ ...fee, chuKy: 'NAM' })[0].truong, 'chuKy');
    assert.equal(validateFeeUpdate({ chuKy: null })[0].truong, 'chuKy');
});
