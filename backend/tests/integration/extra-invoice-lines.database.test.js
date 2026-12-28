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

test('managers add and remove extra lines only while an invoice is unpaid and not overdue', {
    skip: !testDatabaseUrl,
}, async () => {
    const marker = `${Date.now().toString(36)}${Math.random().toString(36).slice(2, 7)}`;
    const ids = { users: [], building: null, apartment: null, invoice: null };
    const server = app.listen(0);

    try {
        for (const role of ['QUAN_LY', 'CU_DAN']) {
            const user = await truyVan(
                `INSERT INTO nguoi_dung (email, mat_khau_hash, ho_ten, vai_tro)
                 VALUES ($1, 'test-hash', $2, $3) RETURNING id`,
                [`extra-${marker}-${role.toLowerCase()}@example.test`, `Extra ${role}`, role],
            );
            ids.users.push(user.rows[0].id);
        }
        ids.building = (await truyVan(
            'INSERT INTO toa_nha (ten, dia_chi) VALUES ($1, $2) RETURNING id',
            [`Extra ${marker}`, 'Local test database'],
        )).rows[0].id;
        ids.apartment = (await truyVan(
            'INSERT INTO can_ho (toa_nha_id, ma_can_ho, dien_tich) VALUES ($1, $2, 50) RETURNING id',
            [ids.building, `EX-${marker}`],
        )).rows[0].id;
        ids.invoice = (await truyVan(
            `INSERT INTO hoa_don_phi (can_ho_id, thang, tong_tien, han_nop, trang_thai)
             VALUES ($1, '2031-01', 100000, CURRENT_DATE + 30, 'CHUA_THANH_TOAN') RETURNING id`,
            [ids.apartment],
        )).rows[0].id;
        const rentLine = (await truyVan(
            `INSERT INTO chi_tiet_hoa_don (hoa_don_id, ten_khoan, so_luong, don_gia, thanh_tien)
             VALUES ($1, 'Tiền thuê', 1, 100000, 100000) RETURNING id`,
            [ids.invoice],
        )).rows[0].id;

        const token = (index, vaiTro) => jwt.sign({ id: ids.users[index], vaiTro }, process.env.JWT_SECRET);
        const manager = token(0, 'QUAN_LY');
        const path = `/api/hoa-don/${ids.invoice}/khoan-phat-sinh`;
        async function request(method, url, expectedStatus, body, auth = manager) {
            const response = await fetch(`http://127.0.0.1:${server.address().port}${url}`, {
                method,
                headers: { authorization: `Bearer ${auth}`, 'content-type': 'application/json' },
                body: body && JSON.stringify(body),
            });
            const result = await response.json();
            assert.equal(response.status, expectedStatus, JSON.stringify(result));
            return result.duLieu;
        }
        const laundry = { tenKhoan: 'Giặt ủi', soLuong: 2.5, donGia: 20000 };

        await request('POST', path, 403, laundry, token(1, 'CU_DAN'));
        for (const wrong of [{ tenKhoan: ' ' }, { soLuong: 0 }, { soLuong: 1.005 }, { donGia: -1 }, { donGia: 1e12 }]) {
            await request('POST', path, 400, { ...laundry, ...wrong });
        }
        await request('POST', '/api/hoa-don/2147483647/khoan-phat-sinh', 404, laundry);

        const added = await request('POST', path, 201, laundry);
        assert.equal(added.tongTien, '150000.00');
        const line = added.chiTiet.find((item) => item.loaiDong === 'PHI_PHAT_SINH');
        assert.equal(line.thanhTien, '50000.00');

        await request('DELETE', `${path}/${rentLine}`, 404);
        const removed = await request('DELETE', `${path}/${line.id}`, 200);
        assert.equal(removed.tongTien, '100000.00');
        assert.equal(removed.chiTiet.length, 1);

        await truyVan(
            `UPDATE hoa_don_phi SET ngay_phat_hanh = CURRENT_DATE - 20 WHERE id = $1`,
            [ids.invoice],
        );
        await request('POST', path, 409, laundry);
        await truyVan('UPDATE hoa_don_phi SET ngay_phat_hanh = CURRENT_DATE WHERE id = $1', [ids.invoice]);
        await truyVan(
            `INSERT INTO thanh_toan (hoa_don_id, nguoi_dung_id, ma_giao_dich, so_tien, phuong_thuc, trang_thai)
             VALUES ($1, $2, $3, 100000, 'TIEN_MAT', 'CHO_XAC_NHAN')`,
            [ids.invoice, ids.users[1], `EX-${marker}`],
        );
        await request('POST', path, 409, laundry);
        const total = await truyVan('SELECT tong_tien FROM hoa_don_phi WHERE id = $1', [ids.invoice]);
        assert.equal(total.rows[0].tong_tien, '100000.00');
    } finally {
        await new Promise((resolve) => { server.close(resolve); });
        if (ids.invoice) {
            // Giao dịch đang chờ bị trigger chặn xóa, nên từ chối trước.
            await truyVan(`UPDATE thanh_toan SET trang_thai = 'TU_CHOI' WHERE hoa_don_id = $1`, [ids.invoice]);
            await truyVan('DELETE FROM thanh_toan WHERE hoa_don_id = $1', [ids.invoice]);
            await truyVan('DELETE FROM chi_tiet_hoa_don WHERE hoa_don_id = $1', [ids.invoice]);
            await truyVan('DELETE FROM hoa_don_phi WHERE id = $1', [ids.invoice]);
        }
        if (ids.apartment) await truyVan('DELETE FROM can_ho WHERE id = $1', [ids.apartment]);
        if (ids.building) await truyVan('DELETE FROM toa_nha WHERE id = $1', [ids.building]);
        await truyVan('DELETE FROM nguoi_dung WHERE id = ANY($1::int[])', [ids.users]);
        await pool.end();
    }
});
