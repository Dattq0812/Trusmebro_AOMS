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

test('a manager creates and edits buildings and apartments', { skip: !testDatabaseUrl }, async () => {
    const marker = `${Date.now().toString(36)}${Math.random().toString(36).slice(2, 7)}`;
    const buildingIds = [];
    let userId;
    const server = app.listen(0);

    try {
        userId = (await truyVan(
            `INSERT INTO nguoi_dung (email, mat_khau_hash, ho_ten, vai_tro)
             VALUES ($1, 'test-hash', 'Building', 'QUAN_LY') RETURNING id`,
            [`building-${marker}@example.test`],
        )).rows[0].id;

        async function request(method, url, expectedStatus, body, vaiTro = 'QUAN_LY') {
            const token = jwt.sign({ id: userId, vaiTro }, process.env.JWT_SECRET);
            const response = await fetch(`http://127.0.0.1:${server.address().port}/api${url}`, {
                method,
                headers: { authorization: `Bearer ${token}`, 'content-type': 'application/json' },
                body: body && JSON.stringify(body),
            });
            const result = await response.json();
            assert.equal(response.status, expectedStatus, JSON.stringify(result));
            return result.duLieu;
        }

        await request('GET', '/toa-nha', 403, undefined, 'CU_DAN');
        await request('POST', '/toa-nha', 400, { ten: ' ', diaChi: 'Quận 1' });
        const first = await request('POST', '/toa-nha', 201, { ten: ` Tòa ${marker} `, diaChi: 'Quận 1' });
        buildingIds.push(first.id);
        assert.deepEqual(first, {
            id: first.id, ten: `Tòa ${marker}`, diaChi: 'Quận 1', soCanHo: 0, soTang: 0,
        });
        await request('POST', '/toa-nha', 409, { ten: `TÒA ${marker}`, diaChi: 'Quận 2' });
        const second = await request('POST', '/toa-nha', 201, { ten: `Tòa B ${marker}`, diaChi: 'Quận 2' });
        buildingIds.push(second.id);
        await request('PATCH', `/toa-nha/${second.id}`, 409, { ten: `Tòa ${marker}`, diaChi: 'Quận 2' });
        const renamed = await request('PATCH', `/toa-nha/${second.id}`, 200, { ten: `Tòa B ${marker}`, diaChi: 'Quận 3' });
        assert.equal(renamed.diaChi, 'Quận 3');
        await request('PATCH', '/toa-nha/2147483647', 404, { ten: `Không có ${marker}`, diaChi: 'x' });

        const apartment = { toaNhaId: first.id, maCanHo: 'A-101', dienTich: 65.5, tang: 1 };
        await request('POST', '/can-ho', 403, apartment, 'CU_DAN');
        await request('POST', '/can-ho', 400, { maCanHo: 'A-101', dienTich: 65.5 });
        await request('POST', '/can-ho', 400, { ...apartment, tang: 40000 });
        await request('POST', '/can-ho', 400, { ...apartment, toaNhaId: 2147483647 });
        const created = await request('POST', '/can-ho', 201, apartment);
        assert.equal(created.tenToaNha, `Tòa ${marker}`);
        assert.equal(created.dienTich, '65.50');
        assert.equal(created.tang, 1);
        await request('POST', '/can-ho', 409, apartment);
        await request('POST', '/can-ho', 201, { ...apartment, toaNhaId: second.id });
        const moved = await request('PATCH', `/can-ho/${created.id}`, 200, { tang: 2, huong: 'Đông' });
        assert.deepEqual([moved.tang, moved.huong, moved.maCanHo], [2, 'Đông', 'A-101']);
        await request('POST', '/can-ho', 201, { ...apartment, maCanHo: 'A-102' });

        const listed = (await request('GET', '/toa-nha', 200)).find((item) => item.id === first.id);
        assert.deepEqual([listed.soCanHo, listed.soTang], [2, 2]);
    } finally {
        await new Promise((resolve) => { server.close(resolve); });
        await truyVan('DELETE FROM can_ho WHERE toa_nha_id = ANY($1::int[])', [buildingIds]);
        await truyVan('DELETE FROM toa_nha WHERE id = ANY($1::int[])', [buildingIds]);
        if (userId) await truyVan('DELETE FROM nguoi_dung WHERE id = $1', [userId]);
        await pool.end();
    }
});
