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

test('quantity fees use the number entered for each apartment', {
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

        const fee = { toaNhaId: ids.building, cachTinh: 'THEO_SO_LUONG' };
        const water = await request('POST', '/khoan-phi', 201, { ...fee, ten: 'Nước', donGia: 12000 });
        const parking = await request('POST', '/khoan-phi', 201, { ...fee, ten: 'Gửi xe', donGia: 100000 });
        const fixed = await request('POST', '/khoan-phi', 201, { ...fee, ten: 'Bảo trì', donGia: 1, cachTinh: 'CO_DINH' });
        const quantities = (soLuong, thang) => ({ thang, soLuong: [{ canHoId: ids.apartment, soLuong }] });

        const empty = await request('GET', `/khoan-phi/${water.id}/so-luong?thang=2031-02`, 200);
        assert.deepEqual([empty[0].soLuong, empty[0].tuThang], [null, null]);
        await request('GET', `/khoan-phi/${water.id}/so-luong`, 400);
        await request('GET', `/khoan-phi/${fixed.id}/so-luong?thang=2031-02`, 409);
        await request('PUT', `/khoan-phi/${water.id}/so-luong`, 400, quantities(-1, '2031-02'));
        await request('PUT', `/khoan-phi/${water.id}/so-luong`, 400, quantities(1.005, '2031-02'));
        await request('PUT', `/khoan-phi/${water.id}/so-luong`, 400, {
            thang: '2031-02', soLuong: [{ canHoId: 2147483647, soLuong: 1 }],
        });

        await request('PUT', `/khoan-phi/${water.id}/so-luong`, 200, quantities(9, '2031-02'));
        await request('PUT', `/khoan-phi/${water.id}/so-luong`, 200, quantities(10, '2031-03'));
        const saved = await request('PUT', `/khoan-phi/${water.id}/so-luong`, 200, quantities(12.5, '2031-03'));
        assert.deepEqual([saved[0].soLuong, saved[0].tuThang, saved[0].daPhatHanh], ['12.50', '2031-03', false]);
        await request('PUT', `/khoan-phi/${water.id}/so-luong`, 200, quantities(99, '2031-04'));
        await request('PUT', `/khoan-phi/${parking.id}/so-luong`, 200, quantities(2, '2031-01'));
        const carried = await request('GET', `/khoan-phi/${parking.id}/so-luong?thang=2031-03`, 200);
        assert.deepEqual([carried[0].soLuong, carried[0].tuThang], ['2.00', '2031-01']);

        const issued = await request('POST', '/hoa-don/phat-hanh', 201, {
            thang: '2031-03', hanNop: '2031-04-10', canHoId: ids.apartment,
        });
        ids.invoice = issued.hoaDon[0].id;
        const invoice = await request('GET', `/hoa-don/${ids.invoice}`, 200);
        assert.deepEqual(
            invoice.chiTiet.map((line) => [line.tenKhoan, line.soLuong, line.thanhTien]),
            [['Nước', '12.50', '150000.00'], ['Gửi xe', '2.00', '200000.00'], ['Bảo trì', '1.00', '1.00']],
        );
        assert.equal((await request('GET', `/khoan-phi/${water.id}/so-luong?thang=2031-03`, 200))[0].daPhatHanh, true);

        // Căn chưa nhập số lượng nào và không còn khoản khác thì không tạo hóa đơn 0 đồng.
        await truyVan('DELETE FROM so_luong_phi WHERE can_ho_id = $1', [ids.apartment]);
        await truyVan(`UPDATE khoan_phi SET cach_tinh = 'THEO_SO_LUONG' WHERE id = $1`, [fixed.id]);
        await request('POST', '/hoa-don/phat-hanh', 400, {
            thang: '2031-05', hanNop: '2031-06-10', canHoId: ids.apartment,
        });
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
