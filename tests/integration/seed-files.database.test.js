const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { Client } = require('pg');

const testDatabaseUrl = process.env.AOMS_TEST_DATABASE_URL;
if (testDatabaseUrl) {
    const url = new URL(testDatabaseUrl);
    if (!['localhost', '127.0.0.1', '::1', '[::1]'].includes(url.hostname)
        || !url.pathname.endsWith('_test')) {
        throw new Error('AOMS_TEST_DATABASE_URL must target a local database whose name ends with _test');
    }
}

test('schema.sql then seed.sql build a full sample database from nothing', {
    skip: !testDatabaseUrl,
}, async () => {
    const read = (file) => fs.readFileSync(path.join(__dirname, '..', '..', file), 'utf8');
    const name = `aoms_seed_${process.pid}_test`;
    const url = new URL(testDatabaseUrl);
    url.pathname = `/${name}`;
    const admin = new Client({ connectionString: testDatabaseUrl });
    await admin.connect();
    await admin.query(`CREATE DATABASE ${name} TEMPLATE template0`);
    const client = new Client({ connectionString: url.href });
    try {
        await client.connect();
        await client.query(read('schema.sql'));
        await client.query(read('seed.sql'));
        await assert.rejects(client.query(read('seed.sql')), /không nạp lần hai/);
        await client.query('ROLLBACK');
        await assert.rejects(client.query(read('schema.sql')), /database trống/);
        await client.query('ROLLBACK');

        const one = async (sql) => Number(Object.values((await client.query(sql)).rows[0])[0]);
        const count = (table) => one(`SELECT COUNT(*) FROM ${table}`);
        assert.deepEqual({
            toaNha: await count('toa_nha'),
            canHo: await count('can_ho'),
            cuDan: await count('cu_dan'),
            thang: await one('SELECT COUNT(DISTINCT thang) FROM hoa_don_phi'),
            hoaDon: await count('hoa_don_phi'),
            suCo: await count('su_co'),
            datTienIch: await count('dat_tien_ich'),
        }, { toaNha: 2, canHo: 120, cuDan: 150, thang: 6, hoaDon: 720, suCo: 80, datTienIch: 200 });

        const wrong = {
            'invoice total differs from its lines': `SELECT COUNT(*) FROM hoa_don_phi h WHERE tong_tien <>
                (SELECT SUM(thanh_tien) FROM chi_tiet_hoa_don WHERE hoa_don_id = h.id)`,
            'approved payment without receipt': `SELECT COUNT(*) FROM thanh_toan t WHERE trang_thai = 'DA_DUYET'
                AND NOT EXISTS (SELECT 1 FROM bien_lai WHERE thanh_toan_id = t.id)`,
            'slot over capacity': `SELECT COUNT(*) FROM (SELECT 1 FROM dat_tien_ich d
                JOIN khung_gio_tien_ich k ON k.id = d.khung_gio_id WHERE d.trang_thai = 'DA_DAT'
                GROUP BY k.id HAVING SUM(d.so_luong) > k.suc_chua) x`,
            'resident over the slot limit': `SELECT COUNT(*) FROM (SELECT 1 FROM dat_tien_ich d
                JOIN khung_gio_tien_ich k ON k.id = d.khung_gio_id WHERE d.trang_thai = 'DA_DAT'
                GROUP BY k.id, d.nguoi_dung_id HAVING SUM(d.so_luong) > k.gioi_han_moi_nguoi) x`,
            'record from the future': `SELECT (SELECT COUNT(*) FROM thanh_toan WHERE tao_luc > NOW())
                + (SELECT COUNT(*) FROM lich_su_su_co WHERE tao_luc > NOW())
                + (SELECT COUNT(*) FROM dat_tien_ich WHERE tao_luc > NOW())`,
        };
        for (const [problem, sql] of Object.entries(wrong)) assert.equal(await one(sql), 0, problem);
        const unpaidFor = (months) => one(`SELECT COUNT(*) FROM (SELECT can_ho_id FROM v_hoa_don_phi_thuc_te
            WHERE trang_thai_hieu_luc IN ('CHUA_THANH_TOAN', 'QUA_HAN') GROUP BY 1 HAVING COUNT(*) >= ${months}) x`);
        assert.ok(await unpaidFor(3) >= 5, 'needs apartments owing more than two months');
        assert.ok(await one(`SELECT COUNT(*) FROM thanh_toan WHERE trang_thai = 'CHO_XAC_NHAN'`) > 0);
        assert.ok(await one(`SELECT COUNT(*) FROM khung_gio_tien_ich WHERE bat_dau > NOW()`) > 0);
    } finally {
        await client.end();
        await admin.query(`DROP DATABASE ${name}`);
        await admin.end();
    }
});
