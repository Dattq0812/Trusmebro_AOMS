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
const { app } = require('../../src/index');
const { pool, truyVan } = require('../../src/db');
const { issueDueInvoices } = require('../../src/jobs/invoiceScheduler');

test('Phase 7 contracts, automatic invoices, service quotas, and technician directory', {
    skip: !testDatabaseUrl,
}, async () => {
    const marker = `${Date.now()}-${Math.floor(Math.random() * 100000)}`;
    const password = 'Phase7IntegrationPassword!23';
    const passwordHash = await bcrypt.hash(password, 8);
    const ids = {
        users: [],
        apartments: [],
        building: null,
        fee: null,
        contracts: [],
        contract: null,
        invoice: null,
        service: null,
        serviceSlot: null,
        bookings: [],
    };
    const server = app.listen(0);
    const baseUrl = `http://127.0.0.1:${server.address().port}`;

    async function request(path, options = {}, expectedStatus = 200) {
        const response = await fetch(`${baseUrl}${path}`, {
            ...options,
            headers: { 'content-type': 'application/json', ...(options.headers || {}) },
        });
        const body = response.status === 204 ? null : await response.json();
        assert.equal(response.status, expectedStatus, `${options.method || 'GET'} ${path}: ${JSON.stringify(body)}`);
        return body;
    }

    try {
        const buildingResult = await truyVan(
            'INSERT INTO toa_nha (ten, dia_chi) VALUES ($1, $2) RETURNING id',
            [`Phase 7 ${marker}`, 'Local test database'],
        );
        ids.building = buildingResult.rows[0].id;

        for (const [suffix, name, role] of [
            ['manager', 'Phase 7 Manager', 'QUAN_LY'],
            ['tenant1', 'Phase 7 Tenant One', 'CU_DAN'],
            ['tenant2', 'Phase 7 Tenant Two', 'CU_DAN'],
            ['technician', 'Phase 7 Technician', 'KY_THUAT'],
        ]) {
            const user = await truyVan(
                `INSERT INTO nguoi_dung (email, mat_khau_hash, ho_ten, vai_tro)
                 VALUES ($1, $2, $3, $4) RETURNING id`,
                [`phase7-${marker}-${suffix}@example.test`, passwordHash, name, role],
            );
            ids.users.push({ id: user.rows[0].id, email: `phase7-${marker}-${suffix}@example.test` });
        }

        for (const code of ['P7-101', 'P7-102']) {
            const apartment = await truyVan(
                `INSERT INTO can_ho (toa_nha_id, ma_can_ho, dien_tich)
                 VALUES ($1, $2, 50) RETURNING id`,
                [ids.building, code],
            );
            ids.apartments.push(apartment.rows[0].id);
        }
        await truyVan(
            `INSERT INTO cu_dan (nguoi_dung_id, can_ho_id, vai_tro_cu_dan, bat_dau)
             VALUES ($1, $2, 'NGUOI_THUE', CURRENT_DATE), ($3, $4, 'NGUOI_THUE', CURRENT_DATE)`,
            [ids.users[1].id, ids.apartments[0], ids.users[2].id, ids.apartments[1]],
        );

        async function login(user) {
            const result = await request('/api/auth/dang-nhap', {
                method: 'POST',
                body: JSON.stringify({ email: user.email, matKhau: password }),
            });
            return { authorization: `Bearer ${result.token}` };
        }
        const manager = await login(ids.users[0]);
        const tenant = await login(ids.users[1]);
        const tenant2 = await login(ids.users[2]);

        const dates = await truyVan(
            `SELECT CURRENT_DATE::text AS today,
                    (CURRENT_DATE + INTERVAL '2 years')::date::text AS end_date`,
        );
        const contractResult = await request('/api/hop-dong', {
            method: 'POST',
            headers: manager,
            body: JSON.stringify({
                canHoId: ids.apartments[0],
                nguoiThueId: ids.users[1].id,
                ngayBatDau: dates.rows[0].today,
                ngayKetThuc: dates.rows[0].end_date,
                tienThue: 10000000,
                ngayPhatHanh: 1,
                ngayDenHan: 10,
            }),
        }, 201);
        ids.contract = contractResult.duLieu.id;
        ids.contracts.push(ids.contract);
        assert.equal(contractResult.duLieu.trangThai, 'NHAP');
        await request(`/api/hop-dong/${ids.contract}/ky`, { method: 'POST', headers: manager });
        await request(`/api/hop-dong/${ids.contract}`, { headers: tenant });
        const lockedContract = await request(`/api/hop-dong/${ids.contract}`, {
            method: 'PATCH',
            headers: manager,
            body: JSON.stringify({ tienThue: 1 }),
        }, 409);
        assert.equal(lockedContract.thanhCong, false);

        const secondContract = await request('/api/hop-dong', {
            method: 'POST',
            headers: manager,
            body: JSON.stringify({
                canHoId: ids.apartments[0],
                nguoiThueId: ids.users[1].id,
                ngayBatDau: dates.rows[0].today,
                tienThue: 11000000,
            }),
        }, 201);
        ids.contracts.push(secondContract.duLieu.id);
        await request(`/api/hop-dong/${secondContract.duLieu.id}/ky`, {
            method: 'POST',
            headers: manager,
        }, 409);

        const fee = await truyVan(
            `INSERT INTO khoan_phi (toa_nha_id, ten, cach_tinh, don_gia)
             VALUES ($1, $2, 'CO_DINH', 150000) RETURNING id`,
            [ids.building, `P7 fee ${marker}`],
        );
        ids.fee = fee.rows[0].id;
        const invoiceResult = await issueDueInvoices();
        const invoice = await truyVan(
            `SELECT id, tong_tien, nguon_phat_hanh FROM hoa_don_phi
             WHERE hop_dong_id = $1 AND thang = TO_CHAR(CURRENT_DATE, 'YYYY-MM')`,
            [ids.contract],
        );
        assert.equal(invoice.rows.length, 1);
        ids.invoice = invoice.rows[0].id;
        assert.equal(invoice.rows[0].nguon_phat_hanh, 'TU_DONG');
        assert.equal(Number(invoice.rows[0].tong_tien), 10150000);
        assert.ok(invoiceResult.issued >= 1);
        const repeatedIssue = await issueDueInvoices();
        assert.equal(repeatedIssue.issued, 0);

        const technicians = await request('/api/nhan-vien/ky-thuat', { headers: manager });
        assert.ok(technicians.duLieu.some((item) => item.email === ids.users[3].email));

        const service = await request('/api/dich-vu', {
            method: 'POST',
            headers: manager,
            body: JSON.stringify({
                toaNhaId: ids.building,
                maDichVu: `P7-${marker}`,
                ten: 'Dịch vụ kiểm thử',
                donGia: 250000,
                thoiLuongPhut: 30,
            }),
        }, 201);
        ids.service = service.duLieu.id;
        const start = new Date(Date.now() + 48 * 60 * 60 * 1000).toISOString();
        const end = new Date(Date.now() + 49 * 60 * 60 * 1000).toISOString();
        const slot = await request(`/api/dich-vu/${ids.service}/khung-gio`, {
            method: 'POST',
            headers: manager,
            body: JSON.stringify({
                batDau: start,
                ketThuc: end,
                sucChua: 2,
                gioiHanMoiNguoi: 1,
            }),
        }, 201);
        ids.serviceSlot = slot.duLieu.id;
        await request(`/api/dich-vu/${ids.service}/dat-cho`, {
            method: 'POST',
            headers: tenant,
            body: JSON.stringify({ khungGioId: ids.serviceSlot, soLuong: 2 }),
        }, 409);
        const booking = await request(`/api/dich-vu/${ids.service}/dat-cho`, {
            method: 'POST',
            headers: tenant,
            body: JSON.stringify({ khungGioId: ids.serviceSlot }),
        }, 201);
        ids.bookings.push(booking.duLieu.id);
        assert.equal(booking.duLieu.thanhTien, '250000.00');
        await request(`/api/dich-vu/${ids.service}/dat-cho`, {
            method: 'POST',
            headers: tenant,
            body: JSON.stringify({ khungGioId: ids.serviceSlot }),
        }, 409);
        const otherBooking = await request(`/api/dich-vu/${ids.service}/dat-cho`, {
            method: 'POST',
            headers: tenant2,
            body: JSON.stringify({ khungGioId: ids.serviceSlot }),
        }, 201);
        ids.bookings.push(otherBooking.duLieu.id);
        const history = await request('/api/dat-dich-vu', { headers: tenant });
        assert.ok(history.duLieu.some((item) => item.id === booking.duLieu.id));
        await request(`/api/dat-dich-vu/${booking.duLieu.id}`, { method: 'DELETE', headers: tenant }, 204);
    } finally {
        await new Promise((resolve) => server.close(resolve));
        if (ids.bookings.length) {
            await truyVan('DELETE FROM dat_dich_vu WHERE id = ANY($1::int[])', [ids.bookings]);
        }
        if (ids.service) await truyVan('DELETE FROM dich_vu WHERE id = $1', [ids.service]);
        if (ids.invoice) await truyVan('DELETE FROM hoa_don_phi WHERE id = $1', [ids.invoice]);
        if (ids.contracts.length) {
            await truyVan('DELETE FROM hop_dong_thue WHERE id = ANY($1::int[])', [ids.contracts]);
        }
        if (ids.fee) await truyVan('DELETE FROM khoan_phi WHERE id = $1', [ids.fee]);
        if (ids.apartments.length) {
            await truyVan('DELETE FROM cu_dan WHERE can_ho_id = ANY($1::int[])', [ids.apartments]);
            await truyVan('DELETE FROM can_ho WHERE id = ANY($1::int[])', [ids.apartments]);
        }
        if (ids.building) await truyVan('DELETE FROM toa_nha WHERE id = $1', [ids.building]);
        if (ids.users.length) {
            await truyVan('DELETE FROM nguoi_dung WHERE id = ANY($1::int[])', [ids.users.map((user) => user.id)]);
        }
        await pool.end();
    }
});
