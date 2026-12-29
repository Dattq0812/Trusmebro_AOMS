const bcrypt = require('bcryptjs');
const { Pool } = require('pg');

const databaseUrl = process.env.AOMS_TEST_DATABASE_URL;
if (!databaseUrl) {
    throw new Error('Set AOMS_TEST_DATABASE_URL to an isolated local *_test database.');
}

const parsedDatabaseUrl = new URL(databaseUrl);
const databaseName = parsedDatabaseUrl.pathname.slice(1);
if (!['localhost', '127.0.0.1', '::1'].includes(parsedDatabaseUrl.hostname)
    || !databaseName.endsWith('_test')) {
    throw new Error('Test data may only be seeded into a local database whose name ends with _test.');
}

const password = 'AomsTest123!';
const seedPrefix = 'aoms-test';
const requiredMigrations = [
    '001_initial_schema.sql',
    '002_phase2_auth_apartment.sql',
    '003_phase3_billing.sql',
    '004_phase4_incidents.sql',
    '005_phase5_services.sql',
    '006_phase6_notifications.sql',
    '007_phase7_contracts_bookings.sql',
    '008_overdue_penalties.sql',
    '009_contract_details.sql',
    '010_contract_pdf_confirmations.sql',
    '011_fix_billing_rules_and_schema_fixes.sql',
];

function futureDate(days, hour = 9) {
    const date = new Date(Date.now() + days * 24 * 60 * 60 * 1000);
    date.setUTCHours(hour, 0, 0, 0);
    return date;
}

function dateOnly(date) {
    return date.toISOString().slice(0, 10);
}

async function insertId(client, query, values) {
    const result = await client.query(query, values);
    return result.rows[0].id;
}

async function seed() {
    const pool = new Pool({
        connectionString: databaseUrl,
        ssl: false,
        max: 1,
        connectionTimeoutMillis: 5000,
    });
    const client = await pool.connect();

    try {
        const database = await client.query('SELECT current_database() AS name');
        if (database.rows[0].name !== databaseName) {
            throw new Error('Connected database does not match AOMS_TEST_DATABASE_URL.');
        }

        const migrationResult = await client.query(
            'SELECT version FROM schema_migrations ORDER BY version',
        );
        const appliedMigrations = new Set(migrationResult.rows.map((row) => row.version));
        const missingMigrations = requiredMigrations.filter((version) => !appliedMigrations.has(version));
        if (missingMigrations.length > 0) {
            throw new Error(`Apply all migrations before seeding: ${missingMigrations.join(', ')}`);
        }

        await client.query('BEGIN');
        await client.query('SELECT pg_advisory_xact_lock($1)', [1732016127]);

        const existing = await client.query(
            'SELECT COUNT(*)::int AS count FROM nguoi_dung WHERE email LIKE $1',
            [`${seedPrefix}-%@example.test`],
        );
        if (existing.rows[0].count > 0) {
            throw new Error(
                'AOMS test fixture already exists. Refusing to duplicate or overwrite it.',
            );
        }

        const passwordHash = await bcrypt.hash(password, 10);
        const managerId = await insertId(
            client,
            `INSERT INTO nguoi_dung (email, mat_khau_hash, ho_ten, sdt, vai_tro)
             VALUES ($1, $2, $3, $4, 'QUAN_LY') RETURNING id`,
            [`${seedPrefix}-manager@example.test`, passwordHash, 'Quản lý kiểm thử', '0900990001'],
        );
        const technicianId = await insertId(
            client,
            `INSERT INTO nguoi_dung (email, mat_khau_hash, ho_ten, sdt, vai_tro)
             VALUES ($1, $2, $3, $4, 'KY_THUAT') RETURNING id`,
            [`${seedPrefix}-technician@example.test`, passwordHash, 'Kỹ thuật kiểm thử', '0900990002'],
        );

        const users = [];
        for (let index = 1; index <= 10; index += 1) {
            const number = String(index).padStart(2, '0');
            const id = await insertId(
                client,
                `INSERT INTO nguoi_dung (email, mat_khau_hash, ho_ten, sdt, vai_tro)
                 VALUES ($1, $2, $3, $4, 'CU_DAN') RETURNING id`,
                [
                    `${seedPrefix}-resident-${number}@example.test`,
                    passwordHash,
                    `Cư dân kiểm thử ${number}`,
                    `09009901${number}`,
                ],
            );
            users.push({ id, number });
        }

        const buildings = [];
        const apartments = [];
        const residents = [];
        const fees = [];
        const invoices = [];
        const payments = [];
        const incidents = [];
        const facilities = [];
        const facilitySlots = [];
        const elevatorRegistrations = [];
        const visitors = [];
        const serviceRegistrations = [];
        const notifications = [];
        const currentMonth = new Date().toISOString().slice(0, 7);
        const dueDate = dateOnly(futureDate(14));

        for (let index = 1; index <= 10; index += 1) {
            const number = String(index).padStart(2, '0');
            const buildingId = await insertId(
                client,
                `INSERT INTO toa_nha (ten, dia_chi)
                 VALUES ($1, $2) RETURNING id`,
                [`AOMS-TEST-Tòa ${number}`, `Địa chỉ dữ liệu thử nghiệm ${number}`],
            );
            buildings.push(buildingId);

            const area = 55 + index * 2.5;
            const apartmentId = await insertId(
                client,
                `INSERT INTO can_ho (toa_nha_id, ma_can_ho, dien_tich)
                 VALUES ($1, $2, $3) RETURNING id`,
                [buildingId, `T${number}-0${index}`, area],
            );
            apartments.push(apartmentId);

            const resident = users[index - 1];
            await client.query(
                `INSERT INTO cu_dan (nguoi_dung_id, can_ho_id, vai_tro_cu_dan, bat_dau)
                 VALUES ($1, $2, $3, CURRENT_DATE - INTERVAL '30 days')`,
                [resident.id, apartmentId, index % 2 === 0 ? 'NGUOI_THUE' : 'CHU_SO_HUU'],
            );
            residents.push({ ...resident, apartmentId, buildingId });

            const feeRate = 5000 + index * 250;
            const feeId = await insertId(
                client,
                `INSERT INTO khoan_phi (toa_nha_id, ten, cach_tinh, don_gia)
                 VALUES ($1, $2, 'THEO_M2', $3) RETURNING id`,
                [buildingId, `AOMS-TEST Phí quản lý ${number}`, feeRate],
            );
            fees.push(feeId);

            const amount = Math.round(area * feeRate * 100) / 100;
            const invoiceId = await insertId(
                client,
                `INSERT INTO hoa_don_phi (can_ho_id, thang, tong_tien, han_nop, trang_thai)
                 VALUES ($1, $2, $3, $4, 'CHUA_THANH_TOAN') RETURNING id`,
                [apartmentId, currentMonth, amount, dueDate],
            );
            invoices.push(invoiceId);
            await client.query(
                `INSERT INTO chi_tiet_hoa_don
                 (hoa_don_id, khoan_phi_id, ten_khoan, so_luong, don_gia, thanh_tien)
                 VALUES ($1, $2, $3, $4, $5, $6)`,
                [invoiceId, feeId, `AOMS-TEST Phí quản lý ${number}`, area, feeRate, amount],
            );

            const paymentId = await insertId(
                client,
                `INSERT INTO thanh_toan
                 (hoa_don_id, nguoi_dung_id, ma_giao_dich, so_tien, phuong_thuc,
                  trang_thai, ghi_chu, duyet_boi, duyet_luc)
                 VALUES ($1, $2, $3, $4, $5, 'DA_DUYET', $6, $7, NOW()) RETURNING id`,
                [
                    invoiceId,
                    resident.id,
                    `AOMS-TEST-TXN-${number}`,
                    amount,
                    index % 2 === 0 ? 'CHUYEN_KHOAN' : 'TIEN_MAT',
                    'Thanh toán dữ liệu thử nghiệm',
                    managerId,
                ],
            );
            payments.push(paymentId);
            await client.query(
                `INSERT INTO bien_lai (thanh_toan_id, hoa_don_id, so_bien_lai, so_tien)
                 VALUES ($1, $2, $3, $4)`,
                [paymentId, invoiceId, `AOMS-TEST-RECEIPT-${number}`, amount],
            );

            const incidentId = await insertId(
                client,
                `INSERT INTO su_co
                 (nguoi_dung_id, can_ho_id, tieu_de, mo_ta, danh_muc, trang_thai, hoan_tat_luc)
                 VALUES ($1, $2, $3, $4, $5, 'DA_DONG', NOW()) RETURNING id`,
                [
                    resident.id,
                    apartmentId,
                    `AOMS-TEST Sự cố ${number}`,
                    `Mô tả sự cố kiểm thử số ${number}.`,
                    index % 2 === 0 ? 'DIEN' : 'NUOC',
                ],
            );
            incidents.push(incidentId);
            await client.query(
                `INSERT INTO phan_cong_su_co
                 (su_co_id, nhan_vien_id, phan_cong_boi, ket_thuc_luc)
                 VALUES ($1, $2, $3, NOW())`,
                [incidentId, technicianId, managerId],
            );
            await client.query(
                `INSERT INTO lich_su_su_co
                 (su_co_id, nguoi_dung_id, hanh_dong, trang_thai_cu, trang_thai_moi, ghi_chu)
                 VALUES ($1, $2, 'DANH_GIA', 'DA_HOAN_TAT', 'DA_DONG', $3)`,
                [incidentId, resident.id, 'Đã hoàn tất kiểm thử'],
            );
            await client.query(
                `INSERT INTO danh_gia_su_co (su_co_id, nguoi_dung_id, diem, nhan_xet)
                 VALUES ($1, $2, $3, $4)`,
                [incidentId, resident.id, (index % 5) + 1, 'Đánh giá dữ liệu thử nghiệm'],
            );

            const facilityId = await insertId(
                client,
                `INSERT INTO tien_ich (toa_nha_id, ten, mo_ta, suc_chua)
                 VALUES ($1, $2, $3, 10) RETURNING id`,
                [buildingId, `AOMS-TEST Tiện ích ${number}`, 'Tiện ích mẫu dành cho kiểm thử'],
            );
            facilities.push(facilityId);

            const slotStart = futureDate(3 + index);
            const slotEnd = new Date(slotStart.getTime() + 60 * 60 * 1000);
            const slotId = await insertId(
                client,
                `INSERT INTO khung_gio_tien_ich
                 (tien_ich_id, bat_dau, ket_thuc, suc_chua)
                 VALUES ($1, $2, $3, 10) RETURNING id`,
                [facilityId, slotStart.toISOString(), slotEnd.toISOString()],
            );
            facilitySlots.push(slotId);
            await client.query(
                `INSERT INTO dat_tien_ich (khung_gio_id, nguoi_dung_id, so_luong)
                 VALUES ($1, $2, 1)`,
                [slotId, resident.id],
            );

            const moveDate = dateOnly(futureDate(5 + index));
            const elevatorId = await insertId(
                client,
                `INSERT INTO dang_ky_thang_may
                 (nguoi_dung_id, can_ho_id, ngay_chuyen, gio_bat_dau, gio_ket_thuc,
                  ghi_chu, trang_thai, duyet_boi, duyet_luc)
                 VALUES ($1, $2, $3, '09:00', '11:00', $4, $5, $6,
                         CASE WHEN $5::varchar = 'CHO_DUYET' THEN NULL ELSE NOW() END)
                 RETURNING id`,
                [
                    resident.id,
                    apartmentId,
                    moveDate,
                    'Đăng ký thang máy dữ liệu thử nghiệm',
                    index % 3 === 0 ? 'CHO_DUYET' : index % 3 === 1 ? 'DA_DUYET' : 'TU_CHOI',
                    index % 3 === 0 ? null : managerId,
                ],
            );
            elevatorRegistrations.push(elevatorId);

            const visitStart = futureDate(1 + index, 10);
            const visitEnd = new Date(visitStart.getTime() + 2 * 60 * 60 * 1000);
            const visitorId = await insertId(
                client,
                `INSERT INTO khach_tham
                 (nguoi_dung_id, can_ho_id, ten_khach, giay_to, bat_dau, ket_thuc, ghi_chu)
                 VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING id`,
                [
                    resident.id,
                    apartmentId,
                    `Khách kiểm thử ${number}`,
                    `TEST-ID-${number}`,
                    visitStart.toISOString(),
                    visitEnd.toISOString(),
                    'Khách mẫu',
                ],
            );
            visitors.push(visitorId);

            const serviceStatus = index % 3 === 0 ? 'CHO_DUYET'
                : index % 3 === 1 ? 'DA_DUYET' : 'TU_CHOI';
            const serviceId = await insertId(
                client,
                `INSERT INTO dang_ky_dich_vu
                 (nguoi_dung_id, can_ho_id, ten_dich_vu, mo_ta, trang_thai, duyet_boi, duyet_luc)
                 VALUES ($1, $2, $3, $4, $5, $6,
                         CASE WHEN $5::varchar = 'CHO_DUYET' THEN NULL ELSE NOW() END)
                 RETURNING id`,
                [
                    resident.id,
                    apartmentId,
                    `AOMS-TEST Dịch vụ ${number}`,
                    'Yêu cầu đăng ký dịch vụ mẫu',
                    serviceStatus,
                    serviceStatus === 'CHO_DUYET' ? null : managerId,
                ],
            );
            serviceRegistrations.push(serviceId);

            const noticeId = await insertId(
                client,
                `INSERT INTO thong_bao
                 (nguoi_dung_tao, tieu_de, noi_dung, pham_vi, can_ho_id)
                 VALUES ($1, $2, $3, 'CAN_HO', $4) RETURNING id`,
                [
                    managerId,
                    `AOMS-TEST Thông báo ${number}`,
                    `Nội dung thông báo kiểm thử cho căn hộ ${number}.`,
                    apartmentId,
                ],
            );
            notifications.push(noticeId);
            await client.query(
                `INSERT INTO thong_bao_nguoi_nhan (thong_bao_id, nguoi_dung_id, da_doc_luc)
                 VALUES ($1, $2, CASE WHEN $3 THEN NOW() ELSE NULL END)`,
                [noticeId, resident.id, index % 2 === 0],
            );
        }

        const counts = {
            nguoi_dung: users.length + 2,
            toa_nha: buildings.length,
            can_ho: apartments.length,
            cu_dan: residents.length,
            khoan_phi: fees.length,
            hoa_don_phi: invoices.length,
            chi_tiet_hoa_don: invoices.length,
            thanh_toan: payments.length,
            bien_lai: payments.length,
            su_co: incidents.length,
            phan_cong_su_co: incidents.length,
            lich_su_su_co: incidents.length,
            danh_gia_su_co: incidents.length,
            tien_ich: facilities.length,
            khung_gio_tien_ich: facilitySlots.length,
            dat_tien_ich: facilitySlots.length,
            dang_ky_thang_may: elevatorRegistrations.length,
            khach_tham: visitors.length,
            dang_ky_dich_vu: serviceRegistrations.length,
            thong_bao: notifications.length,
            thong_bao_nguoi_nhan: notifications.length,
        };
        if (Object.entries(counts).some(([table, count]) => table !== 'nguoi_dung' && count !== 10)
            || counts.nguoi_dung !== 12) {
            throw new Error('Generated row counts do not match the requested test dataset size.');
        }

        await client.query('COMMIT');
        console.log(`Seeded database: ${databaseName}`);
        console.log('Rows inserted per business table:');
        for (const [table, count] of Object.entries(counts)) {
            console.log(`  ${table}: ${count}`);
        }
        console.log(`\nShared test password: ${password}`);
        console.log(`Manager: ${seedPrefix}-manager@example.test`);
        console.log(`Technician: ${seedPrefix}-technician@example.test`);
        console.log(`Residents: ${seedPrefix}-resident-01@example.test through ${seedPrefix}-resident-10@example.test`);
    } catch (error) {
        await client.query('ROLLBACK');
        throw error;
    } finally {
        client.release();
        await pool.end();
    }
}

seed().catch((error) => {
    console.error(`Test data seed failed: ${error.message}`);
    process.exitCode = 1;
});
