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

test('elevator times never overlap, facilities can be edited, visitors are checked in and out', {
    skip: !testDatabaseUrl,
}, async () => {
    const marker = `${Date.now().toString(36)}${Math.random().toString(36).slice(2, 7)}`;
    const ids = { users: [], building: null, facility: null };
    const server = app.listen(0);

    try {
        const tokens = {};
        for (const [name, vaiTro] of [['manager', 'QUAN_LY'], ['resident', 'CU_DAN']]) {
            const id = (await truyVan(
                `INSERT INTO nguoi_dung (email, mat_khau_hash, ho_ten, vai_tro)
                 VALUES ($1, 'test-hash', $2, $3) RETURNING id`,
                [`lift-${name}-${marker}@example.test`, name, vaiTro],
            )).rows[0].id;
            ids.users.push(id);
            tokens[name] = jwt.sign({ id, vaiTro }, process.env.JWT_SECRET);
        }
        ids.building = (await truyVan(
            'INSERT INTO toa_nha (ten, dia_chi) VALUES ($1, $2) RETURNING id',
            [`Lift ${marker}`, 'Local test database'],
        )).rows[0].id;
        const apartment = (await truyVan(
            'INSERT INTO can_ho (toa_nha_id, ma_can_ho, dien_tich) VALUES ($1, $2, 50) RETURNING id',
            [ids.building, `LF-${marker}`],
        )).rows[0].id;
        await truyVan(
            `INSERT INTO cu_dan (nguoi_dung_id, can_ho_id, vai_tro_cu_dan, bat_dau)
             VALUES ($1, $2, 'CHU_SO_HUU', CURRENT_DATE)`,
            [ids.users[1], apartment],
        );

        async function call(who, method, url, body) {
            const response = await fetch(`http://127.0.0.1:${server.address().port}/api${url}`, {
                method,
                headers: { authorization: `Bearer ${tokens[who]}`, 'content-type': 'application/json' },
                body: body && JSON.stringify(body),
            });
            return { status: response.status, ...await response.json() };
        }
        async function request(who, method, url, expectedStatus, body) {
            const result = await call(who, method, url, body);
            assert.equal(result.status, expectedStatus, JSON.stringify(result));
            return result.duLieu;
        }

        const lift = (gioBatDau, gioKetThuc) => ({ canHoId: apartment, ngayChuyen: '2031-05-10', gioBatDau, gioKetThuc });
        const together = await Promise.all([
            call('resident', 'POST', '/thang-may/dang-ky', lift('08:00', '10:00')),
            call('resident', 'POST', '/thang-may/dang-ky', lift('09:00', '11:00')),
        ]);
        assert.deepEqual(together.map((result) => result.status).sort(), [201, 409]);
        const first = together.find((result) => result.status === 201).duLieu;
        await request('manager', 'PATCH', `/thang-may/dang-ky/${first.id}/tu-choi`, 200);
        const morning = await request('resident', 'POST', '/thang-may/dang-ky', 201, lift('08:00', '10:00'));
        const next = await request('resident', 'POST', '/thang-may/dang-ky', 201, lift('10:00', '11:00'));
        await request('manager', 'PATCH', `/thang-may/dang-ky/${morning.id}/duyet`, 200);
        await request('manager', 'PATCH', `/thang-may/dang-ky/${morning.id}/duyet`, 409);
        await truyVan(`UPDATE dang_ky_thang_may SET gio_bat_dau = '09:30' WHERE id = $1`, [next.id]);
        await request('manager', 'PATCH', `/thang-may/dang-ky/${next.id}/duyet`, 409);
        await request('manager', 'PATCH', '/thang-may/dang-ky/2147483647/duyet', 404);

        const facility = await request('manager', 'POST', '/tien-ich', 201, {
            toaNhaId: ids.building, ten: 'Hồ bơi', sucChua: 20,
        });
        ids.facility = facility.id;
        const slot = await request('manager', 'POST', `/tien-ich/${facility.id}/khung-gio`, 201, {
            batDau: '2031-05-10T08:00:00+07:00', ketThuc: '2031-05-10T09:00:00+07:00', sucChua: 15,
        });
        const url = `/tien-ich/${facility.id}`;
        await request('resident', 'PATCH', url, 403, { ten: 'x' });
        await request('manager', 'PATCH', url, 400, {});
        await request('manager', 'PATCH', url, 400, { sucChua: 0 });
        await request('manager', 'PATCH', url, 400, { toaNhaId: ids.building });
        await request('manager', 'PATCH', url, 409, { sucChua: 10 });
        const paused = await request('manager', 'PATCH', url, 200, { ten: 'Hồ bơi trẻ em', sucChua: 15, dangHoatDong: false });
        assert.deepEqual([paused.ten, paused.sucChua, paused.dangHoatDong], ['Hồ bơi trẻ em', 15, false]);
        await request('resident', 'POST', `${url}/dat-cho`, 404, { khungGioId: slot.id });
        await request('manager', 'PATCH', url, 200, { dangHoatDong: true });
        await request('resident', 'POST', `${url}/dat-cho`, 201, { khungGioId: slot.id });

        const visitor = await request('resident', 'POST', '/khach-tham', 201, {
            canHoId: apartment, tenKhach: 'Khách', batDau: '2031-05-10T08:00:00+07:00', ketThuc: '2031-05-10T09:00:00+07:00',
        });
        assert.equal(visitor.trangThai, 'DA_DANG_KY');
        const status = `/khach-tham/${visitor.id}/trang-thai`;
        await request('resident', 'PATCH', status, 403, { trangThai: 'DA_VAO' });
        await request('manager', 'PATCH', status, 409, { trangThai: 'DA_RA' });
        assert.equal((await request('manager', 'PATCH', status, 200, { trangThai: 'DA_VAO' })).maCanHo, `LF-${marker}`);
        await request('manager', 'PATCH', status, 409, { trangThai: 'DA_VAO' });
        assert.equal((await request('manager', 'PATCH', status, 200, { trangThai: 'DA_RA' })).trangThai, 'DA_RA');
    } finally {
        await new Promise((resolve) => { server.close(resolve); });
        const users = [ids.users];
        await truyVan('DELETE FROM khach_tham WHERE nguoi_dung_id = ANY($1::int[])', users);
        await truyVan('DELETE FROM dang_ky_thang_may WHERE nguoi_dung_id = ANY($1::int[])', users);
        await truyVan('DELETE FROM dat_tien_ich WHERE nguoi_dung_id = ANY($1::int[])', users);
        await truyVan('DELETE FROM cu_dan WHERE nguoi_dung_id = ANY($1::int[])', users);
        if (ids.building) {
            await truyVan('DELETE FROM tien_ich WHERE toa_nha_id = $1', [ids.building]);
            await truyVan('DELETE FROM can_ho WHERE toa_nha_id = $1', [ids.building]);
            await truyVan('DELETE FROM toa_nha WHERE id = $1', [ids.building]);
        }
        await truyVan('DELETE FROM nguoi_dung WHERE id = ANY($1::int[])', users);
        await pool.end();
    }
});
