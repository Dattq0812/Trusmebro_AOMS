const test = require('node:test');
const assert = require('node:assert/strict');

const testDatabaseUrl = process.env.AOMS_TEST_DATABASE_URL;
if (testDatabaseUrl) {
    const url = new URL(testDatabaseUrl);
    const databaseName = url.pathname.slice(1);
    if (!['localhost', '127.0.0.1', '::1', '[::1]'].includes(url.hostname)
        || !databaseName.endsWith('_test')) {
        throw new Error('AOMS_TEST_DATABASE_URL must target a local database whose name ends with _test');
    }
    process.env.DATABASE_URL = testDatabaseUrl;
    process.env.DATABASE_SSL = 'false';
}

const jwt = require('jsonwebtoken');
const { app } = require('../../src/index');
const { pool, truyVan } = require('../../src/db');
const { processOverdueInvoices } = require('../../src/jobs/overduePenalty');

test('overdue penalties are transactional, idempotent, tiered, and exclude pending/paid invoices', {
    skip: !testDatabaseUrl,
}, async () => {
    const marker = `${Date.now().toString(36)}${Math.random().toString(36).slice(2, 7)}`;
    const ids = { users: [], apartments: [], invoices: [], payments: [], notificationIds: [], building: null };
    let server;

    try {
        const building = await truyVan(
            'INSERT INTO toa_nha (ten, dia_chi) VALUES ($1, $2) RETURNING id',
            [`Overdue ${marker}`, 'Local test database'],
        );
        const buildingId = building.rows[0].id;
        ids.building = buildingId;

        for (const [suffix, role] of [['manager', 'QUAN_LY'], ['resident', 'CU_DAN']]) {
            const user = await truyVan(
                `INSERT INTO nguoi_dung (email, mat_khau_hash, ho_ten, vai_tro)
                 VALUES ($1, 'test-hash', $2, $3) RETURNING id`,
                [`overdue-${marker}-${suffix}@example.test`, `Overdue ${suffix}`, role],
            );
            ids.users.push({ id: user.rows[0].id, role });
        }

        const apartmentCodes = [
            `OVP-${marker}-U`,
            `OVP-${marker}-P`,
            `OVP-${marker}-D`,
            `OVP-${marker}-B`,
        ];
        for (const code of apartmentCodes) {
            const apartment = await truyVan(
                `INSERT INTO can_ho (toa_nha_id, ma_can_ho, dien_tich)
                 VALUES ($1, $2, 50) RETURNING id`,
                [buildingId, code],
            );
            ids.apartments.push(apartment.rows[0].id);
            await truyVan(
                `INSERT INTO cu_dan (nguoi_dung_id, can_ho_id, vai_tro_cu_dan, bat_dau)
                 VALUES ($1, $2, 'NGUOI_THUE', CURRENT_DATE)`,
                [ids.users[1].id, apartment.rows[0].id],
            );
        }

        const month = (await truyVan(
            `SELECT TO_CHAR((NOW() AT TIME ZONE 'Asia/Ho_Chi_Minh')::date, 'YYYY-MM') AS month`,
        )).rows[0].month;
        const invoiceStatuses = [
            'CHUA_THANH_TOAN',
            'CHUA_THANH_TOAN',
            'CHUA_THANH_TOAN',
            'CHUA_THANH_TOAN',
        ];
        for (let index = 0; index < apartmentCodes.length; index += 1) {
            const daysSinceIssue = index === 3 ? 15 : 19;
            const invoice = await truyVan(
                `INSERT INTO hoa_don_phi
                 (can_ho_id, thang, tong_tien, han_nop, ngay_phat_hanh, trang_thai)
                 VALUES (
                     $1, $2, 10000000,
                     (NOW() AT TIME ZONE 'Asia/Ho_Chi_Minh')::date - 4,
                     (NOW() AT TIME ZONE 'Asia/Ho_Chi_Minh')::date - $4::int,
                     $3
                 )
                 RETURNING id`,
                [ids.apartments[index], month, invoiceStatuses[index], daysSinceIssue],
            );
            ids.invoices.push(invoice.rows[0].id);
            await truyVan(
                `INSERT INTO chi_tiet_hoa_don
                 (hoa_don_id, khoan_phi_id, ten_khoan, so_luong, don_gia, thanh_tien)
                 VALUES ($1, NULL, 'Tiền gốc', 1, 10000000, 10000000)`,
                [invoice.rows[0].id],
            );
        }
        const paidPayment = await truyVan(
            `INSERT INTO thanh_toan
             (hoa_don_id, nguoi_dung_id, ma_giao_dich, so_tien, phuong_thuc, trang_thai)
             VALUES ($1, $2, $3, 10000000, 'CHUYEN_KHOAN', 'DA_DUYET')
             RETURNING id`,
            [ids.invoices[2], ids.users[1].id, `OVP-${marker}-PAID`],
        );
        ids.payments.push(paidPayment.rows[0].id);
        const payment = await truyVan(
            `INSERT INTO thanh_toan
             (hoa_don_id, nguoi_dung_id, ma_giao_dich, so_tien, phuong_thuc, trang_thai)
             VALUES ($1, $2, $3, 10000000, 'TIEN_MAT', 'CHO_XAC_NHAN')
             RETURNING id`,
            [ids.invoices[1], ids.users[1].id, `OVP-${marker}-PAYMENT`],
        );
        ids.payments.push(payment.rows[0].id);
        const graceBoundary = await truyVan(
            `SELECT trang_thai_hieu_luc, so_ngay_qua_han
             FROM v_hoa_don_phi_thuc_te WHERE id = $1`,
            [ids.invoices[3]],
        );
        assert.equal(graceBoundary.rows[0].trang_thai_hieu_luc, 'CHUA_THANH_TOAN');
        assert.equal(graceBoundary.rows[0].so_ngay_qua_han, 0);
        const excludeApartmentCodes = (await truyVan(
            'SELECT ma_can_ho FROM can_ho WHERE ma_can_ho <> $1',
            [apartmentCodes[0]],
        )).rows.map((row) => row.ma_can_ho);

        const dryRun = await processOverdueInvoices({
            dryRun: true,
            excludeApartments: excludeApartmentCodes,
        });
        assert.equal(dryRun.processed, 1);
        assert.equal(dryRun.penaltyLinesCreated, 1);
        assert.equal(dryRun.alertsCreated, 1);
        assert.equal((await truyVan(
            'SELECT COUNT(*)::int AS count FROM chi_tiet_hoa_don WHERE hoa_don_id = $1 AND loai_dong = $2',
            [ids.invoices[0], 'PHU_THU_QUA_HAN'],
        )).rows[0].count, 0);
        const rolledBackState = await truyVan(
            `SELECT hd.tong_tien, hd.cap_canh_bao, hd.so_tien_phat,
                    COUNT(w.id)::int AS alert_count
             FROM hoa_don_phi hd
             LEFT JOIN hoa_don_canh_bao_qua_han w ON w.hoa_don_id = hd.id
             WHERE hd.id = $1
             GROUP BY hd.id`,
            [ids.invoices[0]],
        );
        assert.equal(rolledBackState.rows[0].tong_tien, '10000000.00');
        assert.equal(rolledBackState.rows[0].cap_canh_bao, 0);
        assert.equal(rolledBackState.rows[0].so_tien_phat, '0.00');
        assert.equal(rolledBackState.rows[0].alert_count, 0);
        const excludedInvoices = await truyVan(
            `SELECT COUNT(DISTINCT hd.id)::int AS count
             FROM hoa_don_phi hd
             LEFT JOIN chi_tiet_hoa_don ct
               ON ct.hoa_don_id = hd.id AND ct.loai_dong = 'PHU_THU_QUA_HAN'
             LEFT JOIN hoa_don_canh_bao_qua_han warning ON warning.hoa_don_id = hd.id
             WHERE hd.id = ANY($1::int[]) AND ct.id IS NULL AND warning.id IS NULL`,
            [ids.invoices.slice(1)],
        );
        assert.equal(excludedInvoices.rows[0].count, 3);

        const applied = await processOverdueInvoices({
            excludeApartments: excludeApartmentCodes,
        });
        assert.equal(applied.processed, 1);
        assert.equal(applied.penaltyLinesCreated, 1);
        assert.equal(applied.alertsCreated, 1);
        assert.equal(applied.recipientsCreated, 1);

        const repeated = await processOverdueInvoices({
            excludeApartments: excludeApartmentCodes,
        });
        assert.equal(repeated.penaltyLinesCreated, 0);
        assert.equal(repeated.penaltyLinesUpdated, 0);
        assert.equal(repeated.alertsCreated, 0);

        await truyVan(
            `UPDATE hoa_don_phi
             SET ngay_phat_hanh = (NOW() AT TIME ZONE 'Asia/Ho_Chi_Minh')::date - 23
             WHERE id = $1`,
            [ids.invoices[0]],
        );
        const escalated = await processOverdueInvoices({
            excludeApartments: excludeApartmentCodes,
        });
        assert.equal(escalated.penaltyLinesUpdated, 1);
        assert.equal(escalated.alertsCreated, 1);

        const invoiceState = await truyVan(
            `SELECT hd.tong_tien, hd.cap_canh_bao, hd.so_tien_phat,
                    COUNT(ct.id)::int AS penalty_line_count
             FROM hoa_don_phi hd
             JOIN chi_tiet_hoa_don ct ON ct.hoa_don_id = hd.id
             WHERE hd.id = $1 AND ct.loai_dong = 'PHU_THU_QUA_HAN'
             GROUP BY hd.id`,
            [ids.invoices[0]],
        );
        assert.equal(invoiceState.rows[0].tong_tien, '10150000.00');
        assert.equal(invoiceState.rows[0].cap_canh_bao, 2);
        assert.equal(invoiceState.rows[0].so_tien_phat, '150000.00');
        assert.equal(invoiceState.rows[0].penalty_line_count, 1);

        const alerts = await truyVan(
            `SELECT id, thong_bao_id FROM hoa_don_canh_bao_qua_han
             WHERE hoa_don_id = $1 ORDER BY cap_canh_bao`,
            [ids.invoices[0]],
        );
        assert.equal(alerts.rows.length, 2);
        ids.notificationIds = alerts.rows.map((row) => row.thong_bao_id).filter(Boolean);

        server = app.listen(0);
        const managerToken = jwt.sign({ id: ids.users[0].id, vaiTro: 'QUAN_LY' }, process.env.JWT_SECRET);
        const residentToken = jwt.sign({ id: ids.users[1].id, vaiTro: 'CU_DAN' }, process.env.JWT_SECRET);
        const invoiceResponse = await fetch(
            `http://127.0.0.1:${server.address().port}/api/hoa-don/${ids.invoices[0]}`,
            { headers: { authorization: `Bearer ${residentToken}` } },
        );
        const invoiceBody = await invoiceResponse.json();
        assert.equal(invoiceResponse.status, 200);
        assert.equal(invoiceBody.duLieu.tienPhat, '150000.00');
        assert.equal(invoiceBody.duLieu.capCanhBao, 2);
        assert.ok(invoiceBody.duLieu.chiTiet.some((line) => line.loaiDong === 'PHU_THU_QUA_HAN'));

        const reportUrl = `http://127.0.0.1:${server.address().port}/api/bao-cao/cong-no/chi-tiet?capCanhBao=2`;
        const managerResponse = await fetch(reportUrl, {
            headers: { authorization: `Bearer ${managerToken}` },
        });
        const report = await managerResponse.json();
        assert.equal(managerResponse.status, 200);
        assert.ok(report.duLieu.some((row) => row.id === ids.invoices[0] && row.capCanhBao === 2));
        const residentResponse = await fetch(reportUrl, {
            headers: { authorization: `Bearer ${residentToken}` },
        });
        assert.equal(residentResponse.status, 403);
    } finally {
        if (server) {
            await new Promise((resolve) => server.close(resolve));
        }
        if (ids.invoices.length) {
            const notifications = await truyVan(
                `SELECT thong_bao_id FROM hoa_don_canh_bao_qua_han
                 WHERE hoa_don_id = ANY($1::int[]) AND thong_bao_id IS NOT NULL`,
                [ids.invoices],
            );
            ids.notificationIds.push(...notifications.rows.map((row) => row.thong_bao_id));
            await truyVan('DELETE FROM bien_lai WHERE hoa_don_id = ANY($1::int[])', [ids.invoices]);
            await truyVan('ALTER TABLE thanh_toan DISABLE TRIGGER trg_thanh_toan_guard_lock');
            await truyVan('ALTER TABLE chi_tiet_hoa_don DISABLE TRIGGER trg_chi_tiet_hoa_don_guard_lock');
            try {
                await truyVan('DELETE FROM hoa_don_canh_bao_qua_han WHERE hoa_don_id = ANY($1::int[])', [ids.invoices]);
                await truyVan('DELETE FROM thanh_toan WHERE id = ANY($1::int[])', [ids.payments]);
                await truyVan('DELETE FROM chi_tiet_hoa_don WHERE hoa_don_id = ANY($1::int[])', [ids.invoices]);
                await truyVan('DELETE FROM hoa_don_phi WHERE id = ANY($1::int[])', [ids.invoices]);
            } finally {
                await truyVan('ALTER TABLE chi_tiet_hoa_don ENABLE TRIGGER trg_chi_tiet_hoa_don_guard_lock');
                await truyVan('ALTER TABLE thanh_toan ENABLE TRIGGER trg_thanh_toan_guard_lock');
            }
        }
        if (ids.notificationIds.length) {
            await truyVan('DELETE FROM thong_bao WHERE id = ANY($1::int[])', [ids.notificationIds]);
        }
        if (ids.apartments.length) {
            await truyVan('DELETE FROM cu_dan WHERE can_ho_id = ANY($1::int[])', [ids.apartments]);
            await truyVan('DELETE FROM can_ho WHERE id = ANY($1::int[])', [ids.apartments]);
        }
        if (ids.users.length) {
            await truyVan('DELETE FROM nguoi_dung WHERE id = ANY($1::int[])', [ids.users.map((user) => user.id)]);
        }
        if (ids.building) {
            await truyVan('DELETE FROM toa_nha WHERE id = $1', [ids.building]);
        }
        await pool.end();
    }
});
