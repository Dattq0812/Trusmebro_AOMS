const test = require('node:test');
const assert = require('node:assert/strict');
const jwt = require('jsonwebtoken');
const { app } = require('../../src/index');

async function request(path, options) {
    const server = app.listen(0);
    const address = server.address();
    try {
        return await fetch(`http://127.0.0.1:${address.port}${path}`, options);
    } finally {
        await new Promise((resolve) => server.close(resolve));
    }
}

test('health endpoint returns a normalized success response', async () => {
    const response = await request('/health');
    const body = await response.json();

    assert.ok([200, 503].includes(response.status));
    if (response.status === 200) {
        assert.equal(body.thanhCong, true);
        assert.equal(body.duLieu.trangThai, 'OK');
        assert.equal(body.duLieu.database, 'OK');
    } else {
        assert.equal(body.thanhCong, false);
        assert.equal(body.duLieu.database, 'LOI');
    }
});

test('public demo endpoint returns clearly marked sample data without authentication', async () => {
    const response = await request('/api/demo');
    const body = await response.json();

    assert.equal(response.status, 200);
    assert.equal(body.thanhCong, true);
    assert.equal(body.duLieu.chiLaDuLieuMau, true);
    assert.equal(body.duLieu.canHo[0].maCanHo, 'DEMO-101');
    assert.equal(body.duLieu.hoaDon[0].id, body.duLieu.thanhToan[0].hoaDonId);
});

test('unknown endpoint returns a normalized error response', async () => {
    const response = await request('/not-found');
    const body = await response.json();

    assert.equal(response.status, 404);
    assert.equal(body.thanhCong, false);
    assert.equal(body.loi, 'Không tìm thấy tài nguyên');
});

test('login rejects invalid input before accessing the database', async () => {
    const response = await request('/api/auth/dang-nhap', {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ email: 'invalid', matKhau: '' }),
    });
    const body = await response.json();

    assert.equal(response.status, 400);
    assert.equal(body.thanhCong, false);
    assert.equal(body.loi, 'Dữ liệu không hợp lệ');
    assert.equal(body.chiTiet.length, 2);
});

test('protected apartment endpoint rejects requests without a token', async () => {
    const response = await request('/api/can-ho');
    const body = await response.json();

    assert.equal(response.status, 401);
    assert.equal(body.thanhCong, false);
});

test('resident cannot access an admin-only user management endpoint', async () => {
    const token = jwt.sign({ id: 2, vaiTro: 'CU_DAN' }, process.env.JWT_SECRET);
    const response = await request('/api/nguoi-dung', {
        method: 'POST',
        headers: {
            authorization: `Bearer ${token}`,
            'content-type': 'application/json',
        },
        body: JSON.stringify({}),
    });
    const body = await response.json();

    assert.equal(response.status, 403);
    assert.equal(body.thanhCong, false);
});

test('admin apartment assignment validates route and body before database access', async () => {
    const token = jwt.sign({ id: 1, vaiTro: 'QUAN_LY' }, process.env.JWT_SECRET);
    const response = await request('/api/can-ho/not-an-id/cu-dan', {
        method: 'POST',
        headers: {
            authorization: `Bearer ${token}`,
            'content-type': 'application/json',
        },
        body: JSON.stringify({}),
    });
    const body = await response.json();

    assert.equal(response.status, 400);
    assert.equal(body.loi, 'ID căn hộ không hợp lệ');
});

test('billing invoice endpoint requires authentication', async () => {
    const response = await request('/api/hoa-don');
    const body = await response.json();

    assert.equal(response.status, 401);
    assert.equal(body.thanhCong, false);
});

test('resident cannot configure a fee', async () => {
    const token = jwt.sign({ id: 2, vaiTro: 'CU_DAN' }, process.env.JWT_SECRET);
    const response = await request('/api/khoan-phi', {
        method: 'POST',
        headers: {
            authorization: `Bearer ${token}`,
            'content-type': 'application/json',
        },
        body: JSON.stringify({
            toaNhaId: 1,
            ten: 'Phí không hợp lệ',
            cachTinh: 'CO_DINH',
            donGia: 100,
        }),
    });
    const body = await response.json();

    assert.equal(response.status, 403);
    assert.equal(body.thanhCong, false);
});

test('resident cannot create a service catalog entry', async () => {
    const token = jwt.sign({ id: 2, vaiTro: 'CU_DAN' }, process.env.JWT_SECRET);
    const response = await request('/api/dich-vu', {
        method: 'POST',
        headers: {
            authorization: `Bearer ${token}`,
            'content-type': 'application/json',
        },
        body: JSON.stringify({}),
    });
    const body = await response.json();

    assert.equal(response.status, 403);
    assert.equal(body.thanhCong, false);
});

test('resident cannot list the technician directory', async () => {
    const token = jwt.sign({ id: 2, vaiTro: 'CU_DAN' }, process.env.JWT_SECRET);
    const response = await request('/api/nhan-vien/ky-thuat', {
        headers: { authorization: `Bearer ${token}` },
    });
    const body = await response.json();

    assert.equal(response.status, 403);
    assert.equal(body.thanhCong, false);
});

test('rental contract creation validates payload before accessing the database', async () => {
    const token = jwt.sign({ id: 1, vaiTro: 'QUAN_LY' }, process.env.JWT_SECRET);
    const response = await request('/api/hop-dong', {
        method: 'POST',
        headers: {
            authorization: `Bearer ${token}`,
            'content-type': 'application/json',
        },
        body: JSON.stringify({ canHoId: 0, nguoiThueId: 0, tienThue: 0 }),
    });
    const body = await response.json();

    assert.equal(response.status, 400);
    assert.equal(body.thanhCong, false);
    assert.equal(body.loi, 'Dữ liệu không hợp lệ');
});

test('admin billing request validates month before database access', async () => {
    const token = jwt.sign({ id: 1, vaiTro: 'QUAN_LY' }, process.env.JWT_SECRET);
    const response = await request('/api/hoa-don/phat-hanh', {
        method: 'POST',
        headers: {
            authorization: `Bearer ${token}`,
            'content-type': 'application/json',
        },
        body: JSON.stringify({ thang: '2026-13', hanNop: '2026-11-30' }),
    });
    const body = await response.json();

    assert.equal(response.status, 400);
    assert.equal(body.loi, 'Dữ liệu không hợp lệ');
});

test('incident endpoint requires authentication', async () => {
    const response = await request('/api/su-co');
    const body = await response.json();

    assert.equal(response.status, 401);
    assert.equal(body.thanhCong, false);
});

test('resident incident creation validates input before database access', async () => {
    const token = jwt.sign({ id: 2, vaiTro: 'CU_DAN' }, process.env.JWT_SECRET);
    const response = await request('/api/su-co', {
        method: 'POST',
        headers: {
            authorization: `Bearer ${token}`,
            'content-type': 'application/json',
        },
        body: JSON.stringify({ canHoId: 0, tieuDe: '', moTa: '' }),
    });
    const body = await response.json();

    assert.equal(response.status, 400);
    assert.equal(body.loi, 'Dữ liệu không hợp lệ');
    assert.equal(body.chiTiet.length, 3);
});

test('resident cannot accept an incident', async () => {
    const token = jwt.sign({ id: 2, vaiTro: 'CU_DAN' }, process.env.JWT_SECRET);
    const response = await request('/api/su-co/1/tiep-nhan', {
        method: 'PATCH',
        headers: { authorization: `Bearer ${token}` },
    });
    const body = await response.json();

    assert.equal(response.status, 403);
    assert.equal(body.thanhCong, false);
});

test('incident rating rejects scores outside one to five', async () => {
    const token = jwt.sign({ id: 2, vaiTro: 'CU_DAN' }, process.env.JWT_SECRET);
    const response = await request('/api/su-co/1/danh-gia', {
        method: 'POST',
        headers: {
            authorization: `Bearer ${token}`,
            'content-type': 'application/json',
        },
        body: JSON.stringify({ diem: 6 }),
    });
    const body = await response.json();

    assert.equal(response.status, 400);
    assert.equal(body.loi, 'Dữ liệu không hợp lệ');
});

test('technician role is accepted by user validation', async () => {
    const { validateCreateUser } = require('../../src/validators/user');

    assert.deepEqual(validateCreateUser({
        email: 'tech@example.com',
        matKhau: 'secure-password',
        hoTen: 'Kỹ thuật viên',
        vaiTro: 'KY_THUAT',
    }), []);
});

test('facility API requires authentication', async () => {
    const response = await request('/api/tien-ich');
    assert.equal(response.status, 401);
});

test('resident cannot create a facility', async () => {
    const token = jwt.sign({ id: 2, vaiTro: 'CU_DAN' }, process.env.JWT_SECRET);
    const response = await request('/api/tien-ich', {
        method: 'POST',
        headers: {
            authorization: `Bearer ${token}`,
            'content-type': 'application/json',
        },
        body: JSON.stringify({}),
    });
    assert.equal(response.status, 403);
});

test('admin facility request validates before database access', async () => {
    const token = jwt.sign({ id: 1, vaiTro: 'QUAN_LY' }, process.env.JWT_SECRET);
    const response = await request('/api/tien-ich', {
        method: 'POST',
        headers: {
            authorization: `Bearer ${token}`,
            'content-type': 'application/json',
        },
        body: JSON.stringify({ toaNhaId: 1, ten: '', sucChua: 0 }),
    });
    assert.equal(response.status, 400);
});

test('notification API requires authentication', async () => {
    const response = await request('/api/thong-bao');
    assert.equal(response.status, 401);
});

test('report endpoint rejects invalid filters before database access', async () => {
    const token = jwt.sign({ id: 1, vaiTro: 'QUAN_LY' }, process.env.JWT_SECRET);
    const response = await request('/api/bao-cao/su-co?thang=2026-13', {
        headers: { authorization: `Bearer ${token}` },
    });

    test('overdue debt details require an authenticated manager', async () => {
        const response = await request('/api/bao-cao/cong-no/chi-tiet');
        assert.equal(response.status, 401);

        const residentToken = jwt.sign({ id: 2, vaiTro: 'CU_DAN' }, process.env.JWT_SECRET);
        const residentResponse = await request('/api/bao-cao/cong-no/chi-tiet', {
            headers: { authorization: `Bearer ${residentToken}` },
        });
        assert.equal(residentResponse.status, 403);
    });
    const body = await response.json();
    assert.equal(response.status, 400);
    assert.equal(body.loi, 'Bộ lọc không hợp lệ');
});
