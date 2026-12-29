const test = require('node:test');
const assert = require('node:assert/strict');

const testDatabaseUrl = process.env.AOMS_TEST_DATABASE_URL;
if (testDatabaseUrl) {
    const url = new URL(testDatabaseUrl);
    if (!['localhost', '127.0.0.1', '::1', '[::1]'].includes(url.hostname)
        || !url.pathname.endsWith('_test')) {
        throw new Error('AOMS_TEST_DATABASE_URL must target a local database whose name ends with _test');
    }
    process.env.DATABASE_URL = testDatabaseUrl;
    process.env.DATABASE_SSL = 'false';
}

const jwt = require('jsonwebtoken');
const { app } = require('../../src/index');
const { pool, truyVan } = require('../../src/db');

test('weekly fees are charged once per week inside the monthly invoice', {
    skip: !testDatabaseUrl,
}, async () => {
    const marker = `${Date.now().toString(36)}${Math.random().toString(36).slice(2, 7)}`;
    const ids = { user: null, building: null, apartment: null, invoice: null };
    const server = app.listen(0);

    try {
        ids.user = (await truyVan(
            `INSERT INTO nguoi_dung (email, mat_khau_hash, ho_ten, vai_tro)
             VALUES ($1, 'test-hash', 'Weekly', 'QUAN_LY') RETURNING id`,
            [`weekly-${marker}@example.test`],
        )).rows[0].id;
        ids.building = (await truyVan(
            'INSERT INTO toa_nha (ten, dia_chi) VALUES ($1, $2) RETURNING id',
            [`Weekly ${marker}`, 'Local test database'],
        )).rows[0].id;
        ids.apartment = (await truyVan(
            'INSERT INTO can_ho (toa_nha_id, ma_can_ho, dien_tich) VALUES ($1, $2, 62.35) RETURNING id',
            [ids.building, `WK-${marker}`],
        )).rows[0].id;

        const token = jwt.sign({ id: ids.user, vaiTro: 'QUAN_LY' }, process.env.JWT_SECRET);
        async function request(method, url, expectedStatus, body) {
            const response = await fetch(`http://127.0.0.1:${server.address().port}/api${url}`, {
                method,
                headers: { authorization: `Bearer ${token}`, 'content-type': 'application/json' },
                body: body && JSON.stringify(body),
            });
            const result = await response.json();
            assert.equal(response.status, expectedStatus, JSON.stringify(result));
            return result.duLieu;
        }

        const fee = { toaNhaId: ids.building, cachTinh: 'CO_DINH', donGia: 30000 };
        await request('POST', '/khoan-phi', 400, { ...fee, ten: 'Sai', chuKy: 'NAM' });
        const monthly = await request('POST', '/khoan-phi', 201, { ...fee, ten: 'Gửi xe' });
        assert.equal(monthly.chuKy, 'THANG');
        const weekly = await request('POST', '/khoan-phi', 201, { ...fee, ten: 'Vệ sinh', chuKy: 'TUAN' });
        assert.equal(weekly.chuKy, 'TUAN');
        const area = await request('POST', '/khoan-phi', 201, { ...fee, ten: 'Tưới cây', donGia: 1000 });
        const changed = await request('PATCH', `/khoan-phi/${area.id}`, 200, { cachTinh: 'THEO_M2', chuKy: 'TUAN' });
        assert.equal(changed.chuKy, 'TUAN');

        // Tháng 3/2031 có 5 ngày thứ Hai.
        const issued = await request('POST', '/hoa-don/phat-hanh', 201, {
            thang: '2031-03', hanNop: '2031-04-10', canHoId: ids.apartment,
        });
        ids.invoice = issued.hoaDon[0].id;
        const invoice = await request('GET', `/hoa-don/${ids.invoice}`, 200);
        assert.deepEqual(
            invoice.chiTiet.map((line) => [line.tenKhoan, line.soLuong, line.thanhTien]),
            [
                ['Gửi xe', '1.00', '30000.00'],
                ['Vệ sinh', '5.00', '150000.00'],
                ['Tưới cây', '311.75', '311750.00'],
            ],
        );
        assert.equal(invoice.tongTien, '491750.00');
    } finally {
        await new Promise((resolve) => { server.close(resolve); });
        if (ids.invoice) {
            await truyVan('DELETE FROM chi_tiet_hoa_don WHERE hoa_don_id = $1', [ids.invoice]);
            await truyVan('DELETE FROM hoa_don_phi WHERE id = $1', [ids.invoice]);
        }
        if (ids.building) {
            await truyVan('DELETE FROM khoan_phi WHERE toa_nha_id = $1', [ids.building]);
            await truyVan('DELETE FROM can_ho WHERE toa_nha_id = $1', [ids.building]);
            await truyVan('DELETE FROM toa_nha WHERE id = $1', [ids.building]);
        }
        if (ids.user) await truyVan('DELETE FROM nguoi_dung WHERE id = $1', [ids.user]);
        await pool.end();
    }
});
