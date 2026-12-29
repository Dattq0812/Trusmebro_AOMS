const test = require('node:test');
const assert = require('node:assert/strict');

const testDatabaseUrl = process.env.AOMS_TEST_DATABASE_URL;
if (testDatabaseUrl) {
    const url = new URL(testDatabaseUrl);
    const databaseName = url.pathname.slice(1);
    if (!['localhost', '127.0.0.1', '::1'].includes(url.hostname) || !databaseName.endsWith('_test')) {
        throw new Error('AOMS_TEST_DATABASE_URL must target a local database whose name ends with _test');
    }
    process.env.DATABASE_URL = testDatabaseUrl;
    process.env.DATABASE_SSL = 'false';
}

const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { app } = require('../../src/index');
const { pool, truyVan } = require('../../src/db');

test('Phase 3-6 workflows enforce billing, incident, service, and notice rules', {
    skip: !testDatabaseUrl,
}, async () => {
    const marker = `${Date.now()}-${Math.floor(Math.random() * 100000)}`;
    const emailPrefix = `phase56-${marker}`;
    const ids = {
        users: [],
        apartments: [],
        fee: null,
        invoice: null,
        onlineInvoice: null,
        incident: null,
        technician: null,
        building: null,
        facility: null,
        slots: [],
        bookings: [],
        elevator: null,
        visitor: null,
        service: null,
        notices: [],
    };
    const server = app.listen(0);
    const baseUrl = `http://127.0.0.1:${server.address().port}`;

    async function request(path, options = {}, expectedStatus = 200) {
        const response = await fetch(`${baseUrl}${path}`, {
            ...options,
            headers: {
                'content-type': 'application/json',
                ...(options.headers || {}),
            },
        });
        const body = response.status === 204 ? null : await response.json();
        assert.equal(response.status, expectedStatus, `${options.method || 'GET'} ${path}: ${JSON.stringify(body)}`);
        return body;
    }

    try {
        const health = await request('/health');
        assert.equal(health.duLieu.database, 'OK');

        const passwordHash = await bcrypt.hash('Phase56IntegrationPassword!23', 8);
        const buildingResult = await truyVan(
            'INSERT INTO toa_nha (ten, dia_chi) VALUES ($1, $2) RETURNING id',
            [`Integration ${marker}`, 'Local test database'],
        );
        ids.building = buildingResult.rows[0].id;

        for (const [email, fullName, role] of [
            [`${emailPrefix}-admin@example.test`, 'Integration Manager', 'QUAN_LY'],
            [`${emailPrefix}-resident1@example.test`, 'Integration Resident One', 'CU_DAN'],
            [`${emailPrefix}-resident2@example.test`, 'Integration Resident Two', 'CU_DAN'],
        ]) {
            const user = await truyVan(
                `INSERT INTO nguoi_dung (email, mat_khau_hash, ho_ten, vai_tro)
                 VALUES ($1, $2, $3, $4) RETURNING id`,
                [email, passwordHash, fullName, role],
            );
            ids.users.push({ id: user.rows[0].id, email });
        }

        for (const apartmentCode of ['T-101', 'T-102']) {
            const apartment = await truyVan(
                `INSERT INTO can_ho (toa_nha_id, ma_can_ho, dien_tich)
                 VALUES ($1, $2, 60) RETURNING id`,
                [ids.building, apartmentCode],
            );
            ids.apartments.push(apartment.rows[0].id);
        }
        await truyVan(
            `INSERT INTO cu_dan (nguoi_dung_id, can_ho_id, vai_tro_cu_dan, bat_dau)
             VALUES ($1, $2, 'CHU_SO_HUU', CURRENT_DATE), ($3, $4, 'CHU_SO_HUU', CURRENT_DATE)`,
            [ids.users[1].id, ids.apartments[0], ids.users[2].id, ids.apartments[1]],
        );

        async function login(user) {
            const result = await request('/api/auth/dang-nhap', {
                method: 'POST',
                body: JSON.stringify({ email: user.email, matKhau: 'Phase56IntegrationPassword!23' }),
            });
            return { authorization: `Bearer ${result.token}` };
        }

        await request('/api/auth/dang-nhap', {
            method: 'POST',
            body: JSON.stringify({ email: ids.users[1].email, matKhau: 'wrong-password' }),
        }, 401);
        const manager = await login(ids.users[0]);
        const resident1 = await login(ids.users[1]);
        const resident2 = await login(ids.users[2]);

        const fee = await request('/api/khoan-phi', {
            method: 'POST',
            headers: manager,
            body: JSON.stringify({
                toaNhaId: ids.building,
                ten: `Fee ${marker}`,
                cachTinh: 'THEO_M2',
                donGia: 1.25,
            }),
        }, 201);
        ids.fee = fee.duLieu.id;
        const invoiceMonth = new Date().toISOString().slice(0, 7);
        const dueDate = new Date(Date.now() + 24 * 60 * 60 * 1000).toISOString().slice(0, 10);
        const issuedInvoice = await request('/api/hoa-don/phat-hanh', {
            method: 'POST',
            headers: manager,
            body: JSON.stringify({
                thang: invoiceMonth,
                hanNop: dueDate,
                canHoId: ids.apartments[0],
            }),
        }, 201);
        ids.invoice = issuedInvoice.duLieu.hoaDon[0].id;
        assert.equal(issuedInvoice.duLieu.hoaDon[0].tong_tien, '75.00');
        const duplicateIssue = await request('/api/hoa-don/phat-hanh', {
            method: 'POST',
            headers: manager,
            body: JSON.stringify({
                thang: invoiceMonth,
                hanNop: dueDate,
                canHoId: ids.apartments[0],
            }),
        }, 201);
        assert.equal(duplicateIssue.duLieu.soLuong, 0);
        const residentInvoice = await request(`/api/hoa-don/${ids.invoice}`, { headers: resident1 });
        assert.equal(residentInvoice.duLieu.chiTiet.length, 1);
        assert.equal(
            Number(residentInvoice.duLieu.tongTien),
            residentInvoice.duLieu.chiTiet.reduce((sum, line) => sum + Number(line.thanhTien), 0),
        );
        await request(`/api/hoa-don/${ids.invoice}`, { headers: resident2 }, 403);
        const payment = await request('/api/thanh-toan', {
            method: 'POST',
            headers: resident1,
            body: JSON.stringify({
                hoaDonId: ids.invoice,
                maGiaoDich: `phase56-${marker}`,
                soTien: 75,
                phuongThuc: 'TIEN_MAT',
            }),
        }, 201);
        ids.payment = payment.duLieu.id;
        assert.equal(payment.duLieu.trangThai, 'CHO_XAC_NHAN');
        const pendingInvoice = await request(`/api/hoa-don/${ids.invoice}`, { headers: resident1 });
        assert.equal(pendingInvoice.duLieu.trangThai, 'CHO_XAC_NHAN');
        if (process.env.SIMULATED_PAYMENT_ENABLED === 'true') {
            await request(`/api/thanh-toan/${ids.payment}/xac-nhan-gia-lap`, {
                method: 'PATCH', headers: resident1,
            }, 409);
        }
        await request(`/api/hoa-don/${ids.invoice}/bien-lai`, { headers: resident1 }, 404);
        const paymentQueue = await request('/api/thanh-toan?trangThai=CHO_XAC_NHAN', { headers: manager });
        assert.ok(paymentQueue.duLieu.some((item) => item.id === ids.payment));
        await request(`/api/thanh-toan/${ids.payment}/duyet`, {
            method: 'PATCH',
            headers: manager,
        });
        const receipt = await request(`/api/hoa-don/${ids.invoice}/bien-lai`, { headers: resident1 });
        assert.equal(Number(receipt.duLieu.soTien), 75);
        const paidInvoice = await request(`/api/hoa-don/${ids.invoice}`, { headers: resident1 });
        assert.equal(paidInvoice.duLieu.trangThai, 'DA_THANH_TOAN');
        const residentDebt = await request('/api/cong-no', { headers: resident1 });
        assert.ok(!residentDebt.duLieu.some((item) => item.id === ids.invoice));

        const issuedOnlineInvoice = await request('/api/hoa-don/phat-hanh', {
            method: 'POST',
            headers: manager,
            body: JSON.stringify({
                thang: invoiceMonth,
                hanNop: dueDate,
                canHoId: ids.apartments[1],
            }),
        }, 201);
        ids.onlineInvoice = issuedOnlineInvoice.duLieu.hoaDon[0].id;
        const onlineRequest = {
            method: 'POST',
            headers: resident2,
            body: JSON.stringify({
                hoaDonId: ids.onlineInvoice,
                maGiaoDich: `phase56-online-${marker}`,
                soTien: 75,
                phuongThuc: 'CHUYEN_KHOAN',
            }),
        };
        if (process.env.SIMULATED_PAYMENT_ENABLED === 'true') {
            const onlinePayment = await request('/api/thanh-toan', onlineRequest, 201);
            assert.equal(onlinePayment.duLieu.trangThai, 'CHO_XAC_NHAN');
            assert.equal(onlinePayment.duLieu.duyetLuc, null);
            assert.equal(onlinePayment.duLieu.bienLai, undefined);
            assert.equal(onlinePayment.duLieu.thongTinChuyenKhoan.soTaiKhoan, '0000000000');
            assert.equal(onlinePayment.duLieu.thongTinChuyenKhoan.laDuLieuMau, true);
            assert.equal(
                onlinePayment.duLieu.thongTinChuyenKhoan.noiDung,
                onlinePayment.duLieu.maGiaoDich,
            );
            assert.match(onlinePayment.duLieu.maGiaoDich, /^AOMS-/);
            assert.equal(onlinePayment.duLieu.thanhToanGiaLap, true);
            await assert.rejects(truyVan(
                'UPDATE thanh_toan SET thanh_toan_gia_lap = FALSE WHERE id = $1',
                [onlinePayment.duLieu.id],
            ), /Khong duoc thay doi loai giao dich gia lap/);
            await request(`/api/thanh-toan/${onlinePayment.duLieu.id}/xac-nhan-gia-lap`, {
                method: 'PATCH', headers: resident1,
            }, 404);
            await request(`/api/thanh-toan/${onlinePayment.duLieu.id}/xac-nhan-gia-lap`, {
                method: 'PATCH', headers: manager,
            }, 403);
            await request(`/api/thanh-toan/${onlinePayment.duLieu.id}/duyet`, {
                method: 'PATCH', headers: manager,
            }, 409);
            await request(`/api/thanh-toan/${onlinePayment.duLieu.id}/tu-choi`, {
                method: 'PATCH', headers: manager,
            }, 409);
            const confirmations = await Promise.all([1, 2].map(() => request(
                `/api/thanh-toan/${onlinePayment.duLieu.id}/xac-nhan-gia-lap`,
                { method: 'PATCH', headers: resident2 },
            )));
            const approvedTransfer = confirmations[0];
            assert.equal(confirmations[0].duLieu.bienLai.id, confirmations[1].duLieu.bienLai.id);
            assert.equal(approvedTransfer.duLieu.bienLai.thanhToanGiaLap, true);
            assert.equal(Number(approvedTransfer.duLieu.bienLai.soTien), 75);
            const history = await request('/api/thanh-toan', { headers: manager });
            assert.equal(history.duLieu.find((item) => item.id === onlinePayment.duLieu.id).thanhToanGiaLap, true);
            const simulatedReceipt = await request(`/api/hoa-don/${ids.onlineInvoice}/bien-lai`, { headers: resident2 });
            assert.equal(simulatedReceipt.duLieu.thanhToanGiaLap, true);
            const paidOnlineInvoice = await request(`/api/hoa-don/${ids.onlineInvoice}`, { headers: resident2 });
            assert.equal(paidOnlineInvoice.duLieu.trangThai, 'DA_THANH_TOAN');
        } else {
            const unavailable = await request('/api/thanh-toan', onlineRequest, 409);
            assert.match(unavailable.loi, /chưa được cấu hình/);
            const unpaidInvoice = await request(`/api/hoa-don/${ids.onlineInvoice}`, { headers: resident2 });
            assert.equal(unpaidInvoice.duLieu.trangThai, 'CHUA_THANH_TOAN');
            const history = await request('/api/thanh-toan', { headers: resident2 });
            assert.ok(!history.duLieu.some((item) => item.hoaDonId === ids.onlineInvoice));
            const legacy = await truyVan(
                `INSERT INTO thanh_toan (hoa_don_id, nguoi_dung_id, ma_giao_dich, so_tien, phuong_thuc, trang_thai)
                 VALUES ($1, $2, $3, 75, 'CHUYEN_KHOAN', 'CHO_XAC_NHAN') RETURNING id`,
                [ids.onlineInvoice, ids.users[2].id, `legacy-${marker}`],
            );
            for (const action of ['duyet', 'tu-choi']) {
                await request(`/api/thanh-toan/${legacy.rows[0].id}/${action}`, {
                    method: 'PATCH', headers: manager,
                }, 409);
            }
        }
        const revenue = await request(`/api/bao-cao/doanh-thu?toaNhaId=${ids.building}`, { headers: manager });
        assert.equal(Number(revenue.duLieu[0].doanhThu), 75);

        const technicianUser = await request('/api/nguoi-dung', {
            method: 'POST',
            headers: manager,
            body: JSON.stringify({
                email: `${emailPrefix}-technician@example.test`,
                matKhau: 'Phase56IntegrationPassword!23',
                hoTen: 'Integration Technician',
                vaiTro: 'KY_THUAT',
            }),
        }, 201);
        ids.technician = technicianUser.duLieu.id;
        const technician = await login({ email: `${emailPrefix}-technician@example.test` });
        const incident = await request('/api/su-co', {
            method: 'POST',
            headers: resident1,
            body: JSON.stringify({
                canHoId: ids.apartments[0],
                tieuDe: 'Integration incident',
                moTa: 'Incident lifecycle test',
            }),
        }, 201);
        ids.incident = incident.duLieu.id;
        await request(`/api/su-co/${ids.incident}/danh-gia`, {
            method: 'POST',
            headers: resident1,
            body: JSON.stringify({ diem: 5 }),
        }, 409);
        await request(`/api/su-co/${ids.incident}`, { headers: resident2 }, 403);
        await request(`/api/su-co/${ids.incident}/tiep-nhan`, {
            method: 'PATCH',
            headers: manager,
        });
        await request(`/api/su-co/${ids.incident}/phan-cong`, {
            method: 'PATCH',
            headers: manager,
            body: JSON.stringify({ nhanVienId: ids.technician }),
        });
        await request(`/api/su-co/${ids.incident}/trang-thai`, {
            method: 'PATCH',
            headers: technician,
            body: JSON.stringify({ trangThai: 'DANG_XU_LY' }),
        });
        await request(`/api/su-co/${ids.incident}/trang-thai`, {
            method: 'PATCH',
            headers: technician,
            body: JSON.stringify({ trangThai: 'DA_HOAN_TAT' }),
        });
        await request(`/api/su-co/${ids.incident}/danh-gia`, {
            method: 'POST',
            headers: resident1,
            body: JSON.stringify({ diem: 5 }),
        }, 201);
        const incidentDetail = await request(`/api/su-co/${ids.incident}`, { headers: resident1 });
        assert.equal(incidentDetail.duLieu.trangThai, 'DA_DONG');
        assert.equal(incidentDetail.duLieu.lichSu.length, 6);

        const facility = await request('/api/tien-ich', {
            method: 'POST',
            headers: manager,
            body: JSON.stringify({
                toaNhaId: ids.building,
                ten: `Facility ${marker}`,
                sucChua: 2,
            }),
        }, 201);
        ids.facility = facility.duLieu.id;
        const slotStart = new Date(Date.now() + 48 * 60 * 60 * 1000).toISOString();
        const slotEnd = new Date(Date.now() + 49 * 60 * 60 * 1000).toISOString();
        const slot = await request(`/api/tien-ich/${ids.facility}/khung-gio`, {
            method: 'POST',
            headers: manager,
            body: JSON.stringify({ batDau: slotStart, ketThuc: slotEnd, sucChua: 2 }),
        }, 201);
        ids.slots.push(slot.duLieu.id);
        await request(`/api/tien-ich/${ids.facility}/khung-gio`, {
            method: 'POST',
            headers: manager,
            body: JSON.stringify({ batDau: slotStart, ketThuc: slotEnd, sucChua: 3 }),
        }, 400);

        const simultaneousBookings = await Promise.all([
            request(`/api/tien-ich/${ids.facility}/dat-cho`, {
                method: 'POST',
                headers: resident1,
                body: JSON.stringify({ khungGioId: slot.duLieu.id, soLuong: 2 }),
            }, 201),
            request(`/api/tien-ich/${ids.facility}/dat-cho`, {
                method: 'POST',
                headers: resident1,
                body: JSON.stringify({ khungGioId: slot.duLieu.id, soLuong: 2 }),
            }, 409),
        ]);
        ids.bookings.push(simultaneousBookings[0].duLieu.id);
        const residentFacilities = await request('/api/tien-ich', { headers: resident1 });
        assert.ok(residentFacilities.duLieu.some((item) => item.id === ids.facility));
        await request(`/api/dat-tien-ich/${ids.bookings[0]}`, {
            method: 'DELETE',
            headers: resident1,
        }, 204);

        const moveDate = new Date(Date.now() + 48 * 60 * 60 * 1000).toISOString().slice(0, 10);
        const elevator = await request('/api/thang-may/dang-ky', {
            method: 'POST',
            headers: resident1,
            body: JSON.stringify({
                canHoId: ids.apartments[0],
                ngayChuyen: moveDate,
                gioBatDau: '09:00',
                gioKetThuc: '10:00',
            }),
        }, 201);
        ids.elevator = elevator.duLieu.id;
        await request(`/api/thang-may/dang-ky/${ids.elevator}/duyet`, {
            method: 'PATCH',
            headers: manager,
        });

        const visitStart = new Date(Date.now() + 60 * 60 * 1000).toISOString();
        const visitEnd = new Date(Date.now() + 2 * 60 * 60 * 1000).toISOString();
        const visitor = await request('/api/khach-tham', {
            method: 'POST',
            headers: resident1,
            body: JSON.stringify({
                canHoId: ids.apartments[0],
                tenKhach: 'Integration visitor',
                batDau: visitStart,
                ketThuc: visitEnd,
            }),
        }, 201);
        ids.visitor = visitor.duLieu.id;
        const visitorList = await request('/api/khach-tham', { headers: resident2 });
        assert.ok(!visitorList.duLieu.some((item) => item.id === ids.visitor));

        const service = await request('/api/dang-ky-dich-vu', {
            method: 'POST',
            headers: resident1,
            body: JSON.stringify({ canHoId: ids.apartments[0], tenDichVu: 'Integration service' }),
        }, 201);
        ids.service = service.duLieu.id;
        await request(`/api/dang-ky-dich-vu/${ids.service}/duyet`, {
            method: 'PATCH',
            headers: manager,
        });

        const scopedNotice = await request('/api/thong-bao', {
            method: 'POST',
            headers: manager,
            body: JSON.stringify({
                tieuDe: 'Apartment-scoped integration notice',
                noiDung: 'Visible to only one apartment.',
                phamVi: 'CAN_HO',
                canHoId: ids.apartments[0],
            }),
        }, 201);
        ids.notices.push(scopedNotice.duLieu.id);
        const globalNotice = await request('/api/thong-bao', {
            method: 'POST',
            headers: manager,
            body: JSON.stringify({
                tieuDe: 'Building-wide integration notice',
                noiDung: 'Visible to current residents.',
                phamVi: 'TOAN_KHU',
            }),
        }, 201);
        ids.notices.push(globalNotice.duLieu.id);

        const firstMailbox = await request('/api/thong-bao', { headers: resident1 });
        const secondMailbox = await request('/api/thong-bao', { headers: resident2 });
        assert.ok(firstMailbox.duLieu.some((item) => item.id === ids.notices[0]));
        assert.ok(!secondMailbox.duLieu.some((item) => item.id === ids.notices[0]));
        assert.ok(secondMailbox.duLieu.some((item) => item.id === ids.notices[1]));
        await request(`/api/thong-bao/${ids.notices[0]}/da-doc`, {
            method: 'PATCH',
            headers: resident2,
        }, 404);
        await request(`/api/thong-bao/${ids.notices[0]}/da-doc`, {
            method: 'PATCH',
            headers: resident1,
        });

        for (const report of [
            '/api/bao-cao/doanh-thu',
            '/api/bao-cao/cong-no',
            '/api/bao-cao/su-co',
            '/api/bao-cao/dich-vu',
        ]) {
            const result = await request(`${report}?toaNhaId=${ids.building}`, { headers: manager });
            assert.equal(Array.isArray(result.duLieu), true);
        }
    } finally {
        await new Promise((resolve) => server.close(resolve));
        if (ids.notices.length) {
            await truyVan('DELETE FROM thong_bao WHERE id = ANY($1::int[])', [ids.notices]);
        }
        if (ids.incident) await truyVan('DELETE FROM su_co WHERE id = $1', [ids.incident]);
        if (ids.service) await truyVan('DELETE FROM dang_ky_dich_vu WHERE id = $1', [ids.service]);
        if (ids.visitor) await truyVan('DELETE FROM khach_tham WHERE id = $1', [ids.visitor]);
        if (ids.elevator) await truyVan('DELETE FROM dang_ky_thang_may WHERE id = $1', [ids.elevator]);
        if (ids.bookings.length) await truyVan('DELETE FROM dat_tien_ich WHERE id = ANY($1::int[])', [ids.bookings]);
        if (ids.facility) await truyVan('DELETE FROM tien_ich WHERE id = $1', [ids.facility]);
        for (const invoiceId of [ids.invoice, ids.onlineInvoice]) {
            if (invoiceId) {
                await truyVan('DELETE FROM bien_lai WHERE hoa_don_id = $1', [invoiceId]);
            }
        }
        if (ids.invoice || ids.onlineInvoice) {
            await truyVan('ALTER TABLE thanh_toan DISABLE TRIGGER trg_thanh_toan_guard_lock');
            try {
                await truyVan(
                    'DELETE FROM thanh_toan WHERE hoa_don_id = ANY($1::int[])',
                    [[ids.invoice, ids.onlineInvoice].filter(Boolean)],
                );
            } finally {
                await truyVan('ALTER TABLE thanh_toan ENABLE TRIGGER trg_thanh_toan_guard_lock');
            }
            await truyVan('ALTER TABLE chi_tiet_hoa_don DISABLE TRIGGER trg_chi_tiet_hoa_don_guard_lock');
            try {
                for (const invoiceId of [ids.invoice, ids.onlineInvoice]) {
                    if (invoiceId) {
                        await truyVan('DELETE FROM chi_tiet_hoa_don WHERE hoa_don_id = $1', [invoiceId]);
                    }
                }
            } finally {
                await truyVan('ALTER TABLE chi_tiet_hoa_don ENABLE TRIGGER trg_chi_tiet_hoa_don_guard_lock');
            }
        }
        for (const invoiceId of [ids.invoice, ids.onlineInvoice]) {
            if (invoiceId) {
                await truyVan('DELETE FROM hoa_don_phi WHERE id = $1', [invoiceId]);
            }
        }
        if (ids.fee) await truyVan('DELETE FROM khoan_phi WHERE id = $1', [ids.fee]);
        if (ids.users.length) {
            await truyVan('DELETE FROM cu_dan WHERE nguoi_dung_id = ANY($1::int[])', [ids.users.map((user) => user.id)]);
        }
        if (ids.apartments.length) await truyVan('DELETE FROM can_ho WHERE id = ANY($1::int[])', [ids.apartments]);
        if (ids.building) await truyVan('DELETE FROM toa_nha WHERE id = $1', [ids.building]);
        if (ids.users.length) await truyVan('DELETE FROM nguoi_dung WHERE id = ANY($1::int[])', [ids.users.map((user) => user.id)]);
        await pool.end();
    }
});
