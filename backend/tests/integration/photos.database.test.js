const test = require('node:test');
const assert = require('node:assert/strict');
const http = require('node:http');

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

const PNG = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==', 'base64');

test('incident and receipt photos go to storage and are only readable by the right people', {
    skip: !testDatabaseUrl,
}, async () => {
    // Giả lập Supabase Storage: nhớ tệp theo đường dẫn và kiểm tra khóa.
    const files = new Map();
    const storage = http.createServer(async (req, res) => {
        const chunks = [];
        for await (const chunk of req) chunks.push(chunk);
        if (req.headers.apikey !== 'sb_secret_test' || req.headers.authorization) {
            res.writeHead(401).end();
        } else if (req.method === 'POST') {
            files.set(req.url, { type: req.headers['content-type'], data: Buffer.concat(chunks) });
            res.writeHead(200).end('{}');
        } else if (files.has(req.url)) {
            res.writeHead(200, { 'content-type': files.get(req.url).type }).end(files.get(req.url).data);
        } else {
            res.writeHead(404).end();
        }
    });
    await new Promise((resolve) => { storage.listen(0, '127.0.0.1', resolve); });
    process.env.SUPABASE_URL = `http://127.0.0.1:${storage.address().port}/`;
    process.env.SUPABASE_SERVICE_KEY = 'sb_secret_test';
    process.env.SUPABASE_BUCKET = 'anh-test';
    const { app } = require('../../src/index');
    const { pool, truyVan } = require('../../src/db');

    const marker = `${Date.now().toString(36)}${Math.random().toString(36).slice(2, 7)}`;
    const ids = { users: [], building: null, apartment: null, incident: null, invoice: null, payment: null };
    const server = app.listen(0);

    try {
        const tokens = {};
        for (const [name, vaiTro] of [['manager', 'QUAN_LY'], ['resident', 'CU_DAN'], ['stranger', 'CU_DAN'], ['technician', 'KY_THUAT']]) {
            const id = (await truyVan(
                `INSERT INTO nguoi_dung (email, mat_khau_hash, ho_ten, vai_tro)
                 VALUES ($1, 'test-hash', $2, $3) RETURNING id`,
                [`photo-${name}-${marker}@example.test`, name, vaiTro],
            )).rows[0].id;
            ids.users.push(id);
            tokens[name] = jwt.sign({ id, vaiTro }, process.env.JWT_SECRET);
        }
        ids.building = (await truyVan(
            'INSERT INTO toa_nha (ten, dia_chi) VALUES ($1, $2) RETURNING id',
            [`Photo ${marker}`, 'Local test database'],
        )).rows[0].id;
        ids.apartment = (await truyVan(
            'INSERT INTO can_ho (toa_nha_id, ma_can_ho, dien_tich) VALUES ($1, $2, 50) RETURNING id',
            [ids.building, `PH-${marker}`],
        )).rows[0].id;
        await truyVan(
            `INSERT INTO cu_dan (nguoi_dung_id, can_ho_id, vai_tro_cu_dan, bat_dau)
             VALUES ($1, $2, 'NGUOI_THUE', CURRENT_DATE)`,
            [ids.users[1], ids.apartment],
        );

        async function request(who, method, url, expectedStatus, body, type = 'application/json') {
            const response = await fetch(`http://127.0.0.1:${server.address().port}/api${url}`, {
                method,
                headers: { authorization: `Bearer ${tokens[who]}`, 'content-type': type },
                body: Buffer.isBuffer(body) ? body : body && JSON.stringify(body),
            });
            const data = Buffer.from(await response.arrayBuffer());
            assert.equal(response.status, expectedStatus, data.toString().slice(0, 300));
            if (response.headers.get('content-type')?.startsWith('image/')) return data;
            return JSON.parse(data.toString()).duLieu;
        }

        const report = { canHoId: ids.apartment, tieuDe: 'Đèn hỏng', moTa: 'Đèn hầm xe không sáng' };
        await request('resident', 'POST', '/su-co', 400, { ...report, viTri: 'SAN_THUONG' });
        const incident = await request('resident', 'POST', '/su-co', 201, { ...report, viTri: 'HAM_XE' });
        ids.incident = incident.id;
        assert.deepEqual([incident.viTri, incident.anhUrl], ['HAM_XE', null]);
        const photo = `/su-co/${incident.id}/anh`;
        await request('manager', 'GET', photo, 404);
        await request('resident', 'PUT', photo, 415, { a: 1 });
        await request('resident', 'PUT', photo, 400, Buffer.from('<script>'), 'image/png');
        await request('stranger', 'PUT', photo, 404, PNG, 'image/png');
        const withPhoto = await request('resident', 'PUT', photo, 200, PNG, 'image/png');
        assert.equal(withPhoto.anhUrl, `/api${photo}`);
        assert.deepEqual([...files.keys()], [`/storage/v1/object/anh-test/su-co/${incident.id}`]);
        assert.ok((await request('manager', 'GET', photo, 200)).equals(PNG));
        await request('stranger', 'GET', photo, 403);
        await request('technician', 'GET', photo, 403);
        await request('manager', 'PATCH', `/su-co/${incident.id}/tiep-nhan`, 200);
        await request('resident', 'PUT', photo, 409, PNG, 'image/png');

        const invoice = await truyVan(
            `INSERT INTO hoa_don_phi (can_ho_id, thang, tong_tien, han_nop, trang_thai)
             VALUES ($1, TO_CHAR(CURRENT_DATE, 'YYYY-MM'), 50000, CURRENT_DATE + 10, 'CHUA_THANH_TOAN') RETURNING id`,
            [ids.apartment],
        );
        ids.invoice = invoice.rows[0].id;
        const payment = await request('resident', 'POST', '/thanh-toan', 201, {
            hoaDonId: ids.invoice, maGiaoDich: `photo-${marker}`, soTien: 50000, phuongThuc: 'CHUYEN_KHOAN',
        });
        ids.payment = payment.id;
        assert.deepEqual([payment.trangThai, payment.anhBienLai], ['CHO_XAC_NHAN', null]);
        const receipt = `/thanh-toan/${payment.id}/anh-bien-lai`;
        await request('stranger', 'PUT', receipt, 404, PNG, 'image/png');
        assert.equal((await request('resident', 'PUT', receipt, 200, PNG, 'image/png')).anhBienLai, `/api${receipt}`);
        assert.ok((await request('manager', 'GET', receipt, 200)).equals(PNG));
        await request('stranger', 'GET', receipt, 404);
        await request('technician', 'GET', receipt, 403);
        await request('manager', 'PATCH', `/thanh-toan/${payment.id}/tu-choi`, 200);
        await request('resident', 'PUT', receipt, 409, PNG, 'image/png');
    } finally {
        await new Promise((resolve) => { server.close(resolve); });
        await new Promise((resolve) => { storage.close(resolve); storage.closeAllConnections(); });
        if (ids.payment) await truyVan('DELETE FROM thanh_toan WHERE id = $1', [ids.payment]);
        if (ids.invoice) await truyVan('DELETE FROM hoa_don_phi WHERE id = $1', [ids.invoice]);
        if (ids.incident) {
            await truyVan('DELETE FROM lich_su_su_co WHERE su_co_id = $1', [ids.incident]);
            await truyVan('DELETE FROM su_co WHERE id = $1', [ids.incident]);
        }
        if (ids.apartment) await truyVan('DELETE FROM cu_dan WHERE can_ho_id = $1', [ids.apartment]);
        if (ids.building) {
            await truyVan('DELETE FROM can_ho WHERE toa_nha_id = $1', [ids.building]);
            await truyVan('DELETE FROM toa_nha WHERE id = $1', [ids.building]);
        }
        await truyVan('DELETE FROM nguoi_dung WHERE id = ANY($1::int[])', [ids.users]);
        await pool.end();
    }
});
