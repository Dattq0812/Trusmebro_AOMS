const test = require('node:test');
const assert = require('node:assert/strict');
const crypto = require('node:crypto');

const testDatabaseUrl = process.env.AOMS_TEST_DATABASE_URL;
if (testDatabaseUrl) {
    const url = new URL(testDatabaseUrl);
    const databaseName = url.pathname.slice(1);
    if (!['localhost', '127.0.0.1', '::1'].includes(url.hostname) || !databaseName.endsWith('_test')) {
        throw new Error('AOMS_TEST_DATABASE_URL must target a local database whose name ends with _test');
    }
    process.env.DATABASE_URL = testDatabaseUrl;
    process.env.DATABASE_SSL = 'false';
}

const bcrypt = require('bcryptjs');
const { app } = require('../../src/index');
const { pool, truyVan } = require('../../src/db');
const { weeksInMonth } = require('../../src/utils/billing');
const { issueDueInvoices } = require('../../src/jobs/invoiceScheduler');

test('Phase 7 contracts, automatic invoices, service quotas, and technician directory', {
    skip: !testDatabaseUrl,
}, async () => {
    const marker = `${Date.now()}-${Math.floor(Math.random() * 100000)}`;
    const password = 'Phase7IntegrationPassword!23';
    const passwordHash = await bcrypt.hash(password, 8);
    const ids = {
        users: [],
        apartments: [],
        building: null,
        fee: null,
        contracts: [],
        contract: null,
        invoice: null,
        service: null,
        serviceSlot: null,
        bookings: [],
    };
    const server = app.listen(0);
    const baseUrl = `http://127.0.0.1:${server.address().port}`;

    async function request(path, options = {}, expectedStatus = 200) {
        const response = await fetch(`${baseUrl}${path}`, {
            ...options,
            headers: { 'content-type': 'application/json', ...(options.headers || {}) },
        });
        const body = response.status === 204 ? null : await response.json();
        assert.equal(response.status, expectedStatus, `${options.method || 'GET'} ${path}: ${JSON.stringify(body)}`);
        return body;
    }

    try {
        const buildingResult = await truyVan(
            'INSERT INTO toa_nha (ten, dia_chi) VALUES ($1, $2) RETURNING id',
            [`Phase 7 ${marker}`, 'Local test database'],
        );
        ids.building = buildingResult.rows[0].id;

        for (const [suffix, name, role] of [
            ['manager', 'Phase 7 Manager', 'QUAN_LY'],
            ['tenant1', 'Phase 7 Tenant One', 'CU_DAN'],
            ['tenant2', 'Phase 7 Tenant Two', 'CU_DAN'],
            ['technician', 'Phase 7 Technician', 'KY_THUAT'],
            ['owner', 'Phase 7 Owner', 'CU_DAN'],
        ]) {
            const user = await truyVan(
                `INSERT INTO nguoi_dung (email, mat_khau_hash, ho_ten, vai_tro)
                 VALUES ($1, $2, $3, $4) RETURNING id`,
                [`phase7-${marker}-${suffix}@example.test`, passwordHash, name, role],
            );
            ids.users.push({ id: user.rows[0].id, email: `phase7-${marker}-${suffix}@example.test` });
        }

        for (const code of ['P7-101', 'P7-102']) {
            const apartment = await truyVan(
                `INSERT INTO can_ho (toa_nha_id, ma_can_ho, dien_tich)
                 VALUES ($1, $2, 50) RETURNING id`,
                [ids.building, code],
            );
            ids.apartments.push(apartment.rows[0].id);
        }
        await truyVan(
            `INSERT INTO cu_dan (nguoi_dung_id, can_ho_id, vai_tro_cu_dan, bat_dau)
             VALUES ($1, $2, 'NGUOI_THUE', CURRENT_DATE), ($3, $4, 'NGUOI_THUE', CURRENT_DATE)`,
            [ids.users[1].id, ids.apartments[0], ids.users[2].id, ids.apartments[1]],
        );
        await truyVan(
            `INSERT INTO cu_dan (nguoi_dung_id, can_ho_id, vai_tro_cu_dan, bat_dau)
             VALUES ($1, $2, 'CHU_SO_HUU', CURRENT_DATE), ($1, $3, 'CHU_SO_HUU', CURRENT_DATE)`,
            [ids.users[4].id, ids.apartments[0], ids.apartments[1]],
        );

        async function login(user) {
            const result = await request('/api/auth/dang-nhap', {
                method: 'POST',
                body: JSON.stringify({ email: user.email, matKhau: password }),
            });
            return { authorization: `Bearer ${result.token}` };
        }
        const manager = await login(ids.users[0]);
        const tenant = await login(ids.users[1]);
        const tenant2 = await login(ids.users[2]);
        const owner = await login(ids.users[4]);

        const apartmentList = await request('/api/can-ho', { headers: manager });
        const firstApartment = apartmentList.duLieu.find((item) => item.id === ids.apartments[0]);
        assert.deepEqual(
            firstApartment.cuDan.map((item) => [item.id, item.vaiTroCuDan]),
            [[ids.users[4].id, 'CHU_SO_HUU'], [ids.users[1].id, 'NGUOI_THUE']],
        );

        async function uploadPdf(contractId, authorization, bytes, expectedStatus = 200) {
            const response = await fetch(`${baseUrl}/api/hop-dong/${contractId}/tai-lieu`, {
                method: 'PUT',
                headers: { ...authorization, 'content-type': 'application/pdf' },
                body: bytes,
            });
            const body = response.headers.get('content-type').includes('application/json')
                ? await response.json()
                : null;
            assert.equal(response.status, expectedStatus, `PDF upload: ${JSON.stringify(body)}`);
            return body;
        }

        const contractPdf = Buffer.from('%PDF-1.4\n1 0 obj\n<<>>\nendobj\ntrailer\n<<>>\n%%EOF\n');

        const dates = await truyVan(
            `SELECT CURRENT_DATE::text AS today,
                    (CURRENT_DATE + INTERVAL '2 years')::date::text AS end_date`,
        );
        const contractResult = await request('/api/hop-dong', {
            method: 'POST',
            headers: manager,
            body: JSON.stringify({
                canHoId: ids.apartments[0],
                nguoiThueId: ids.users[1].id,
                nguoiChoThueId: ids.users[4].id,
                ngayBatDau: dates.rows[0].today,
                ngayKetThuc: dates.rows[0].end_date,
                tienThue: 10000000,
                tienDatCoc: 5000000,
                dieuKhoan: 'Giữ gìn căn hộ, thanh toán đúng hạn',
                tenBenChoThue: 'Chủ căn hộ thử nghiệm',
                sdtBenChoThue: '0900123456',
                emailBenChoThue: 'owner@example.test',
                diaChiBenChoThue: 'Địa chỉ chủ căn hộ',
                ngayPhatHanh: 1,
                ngayDenHan: 10,
            }),
        }, 201);
        ids.contract = contractResult.duLieu.id;
        ids.contracts.push(ids.contract);
        assert.match(contractResult.duLieu.maHopDong, /^HD-\d{10}$/);
        assert.equal(contractResult.duLieu.tienDatCoc, '5000000.00');
        assert.equal(contractResult.duLieu.dieuKhoan, 'Giữ gìn căn hộ, thanh toán đúng hạn');
        assert.equal(contractResult.duLieu.tenBenChoThue, 'Chủ căn hộ thử nghiệm');
        assert.equal(contractResult.duLieu.nguoiChoThueId, ids.users[4].id);
        assert.equal(contractResult.duLieu.trangThai, 'NHAP');
        const ownerContract = await request(`/api/hop-dong/${ids.contract}`, { headers: owner });
        assert.equal(ownerContract.duLieu.id, ids.contract);
        const ownerContractList = await request('/api/hop-dong', { headers: owner });
        assert.ok(ownerContractList.duLieu.some((contract) => contract.id === ids.contract));
        await request(`/api/hop-dong/${ids.contract}`, { headers: tenant2 }, 403);
        const uploadedDocument = await uploadPdf(ids.contract, manager, contractPdf);
        assert.equal(uploadedDocument.duLieu.pdfDungLuong, contractPdf.length);
        assert.equal(
            uploadedDocument.duLieu.pdfSha256,
            crypto.createHash('sha256').update(contractPdf).digest('hex'),
        );
        await request(`/api/hop-dong/${ids.contract}/xac-nhan`, {
            method: 'POST',
            headers: tenant2,
        }, 403);
        const prematureSign = await request(`/api/hop-dong/${ids.contract}/ky`, {
            method: 'POST',
            headers: manager,
        }, 409);
        assert.match(prematureSign.loi, /xác nhận của cả chủ sở hữu lẫn người thuê/);
        const ownerConfirmation = await request(`/api/hop-dong/${ids.contract}/xac-nhan`, {
            method: 'POST',
            headers: owner,
        });
        assert.ok(ownerConfirmation.duLieu.chuSoHuuXacNhanLuc);
        await uploadPdf(ids.contract, manager, Buffer.from('%PDF-1.4\nChanged\n%%EOF\n'), 409);
        const tenantConfirmation = await request(`/api/hop-dong/${ids.contract}/xac-nhan`, {
            method: 'POST',
            headers: tenant,
        });
        assert.equal(tenantConfirmation.duLieu.pdfDaXacNhan, true);
        await assert.rejects(
            truyVan(
                'UPDATE hop_dong_tai_lieu SET pdf_data = $1 WHERE hop_dong_id = $2',
                [Buffer.from('%PDF-1.4\nChanged\n%%EOF\n'), ids.contract],
            ),
            /Confirmed contract PDF content and metadata are immutable/,
        );
        const documentDownload = await fetch(`${baseUrl}/api/hop-dong/${ids.contract}/tai-lieu`, {
            headers: tenant,
        });
        assert.equal(documentDownload.status, 200);
        assert.equal(documentDownload.headers.get('content-type'), 'application/pdf');
        assert.deepEqual(Buffer.from(await documentDownload.arrayBuffer()), contractPdf);
        const unauthorizedDownload = await fetch(`${baseUrl}/api/hop-dong/${ids.contract}/tai-lieu`, {
            headers: tenant2,
        });
        assert.equal(unauthorizedDownload.status, 403);
        const signedContract = await request(`/api/hop-dong/${ids.contract}/ky`, {
            method: 'POST',
            headers: manager,
        });
        assert.equal(signedContract.duLieu.kyBoi, ids.users[0].id);
        await request(`/api/hop-dong/${ids.contract}`, { headers: tenant });
        const lockedContract = await request(`/api/hop-dong/${ids.contract}`, {
            method: 'PATCH',
            headers: manager,
            body: JSON.stringify({ tienThue: 1 }),
        }, 409);
        assert.equal(lockedContract.thanhCong, false);

        const secondContract = await request('/api/hop-dong', {
            method: 'POST',
            headers: manager,
            body: JSON.stringify({
                canHoId: ids.apartments[0],
                nguoiThueId: ids.users[1].id,
                nguoiChoThueId: ids.users[4].id,
                ngayBatDau: dates.rows[0].today,
                tienThue: 11000000,
            }),
        }, 201);
        ids.contracts.push(secondContract.duLieu.id);
        const updatedDraft = await request(`/api/hop-dong/${secondContract.duLieu.id}`, {
            method: 'PATCH',
            headers: manager,
            body: JSON.stringify({ tienDatCoc: 1000000, dieuKhoan: 'Điều khoản cập nhật' }),
        });
        assert.equal(updatedDraft.duLieu.tienDatCoc, '1000000.00');
        assert.equal(updatedDraft.duLieu.dieuKhoan, 'Điều khoản cập nhật');
        await uploadPdf(secondContract.duLieu.id, manager, contractPdf);
        await request(`/api/hop-dong/${secondContract.duLieu.id}/xac-nhan`, {
            method: 'POST',
            headers: owner,
        });
        await request(`/api/hop-dong/${secondContract.duLieu.id}/xac-nhan`, {
            method: 'POST',
            headers: tenant,
        });
        await request(`/api/hop-dong/${secondContract.duLieu.id}/ky`, {
            method: 'POST',
            headers: manager,
        }, 409);

        const fee = await truyVan(
            `INSERT INTO khoan_phi (toa_nha_id, ten, cach_tinh, don_gia, chu_ky)
             VALUES ($1, $2, 'CO_DINH', 150000, 'TUAN') RETURNING id`,
            [ids.building, `P7 fee ${marker}`],
        );
        ids.fee = fee.rows[0].id;
        const invoiceResult = await issueDueInvoices();
        const invoice = await truyVan(
            `SELECT id, thang, tong_tien, nguon_phat_hanh FROM hoa_don_phi
             WHERE hop_dong_id = $1 AND thang = TO_CHAR(CURRENT_DATE, 'YYYY-MM')`,
            [ids.contract],
        );
        assert.equal(invoice.rows.length, 1);
        ids.invoice = invoice.rows[0].id;
        assert.equal(invoice.rows[0].nguon_phat_hanh, 'TU_DONG');
        assert.equal(Number(invoice.rows[0].tong_tien), 10000000 + 150000 * weeksInMonth(invoice.rows[0].thang));
        assert.ok(invoiceResult.issued >= 1);
        const terminatedContract = await request(`/api/hop-dong/${ids.contract}/cham-dut`, {
            method: 'POST',
            headers: manager,
            body: JSON.stringify({ ngayChamDut: dates.rows[0].today, lyDo: 'Kết thúc kiểm thử' }),
        });
        assert.equal(terminatedContract.duLieu.chamDutBoi, ids.users[0].id);
        assert.equal(terminatedContract.duLieu.lyDoChamDut, 'Kết thúc kiểm thử');
        const repeatedIssue = await issueDueInvoices();
        assert.equal(repeatedIssue.issued, 0);

        const technicians = await request('/api/nhan-vien/ky-thuat', { headers: manager });
        const technician = technicians.duLieu.find((item) => item.email === ids.users[3].email);
        assert.equal(technician.soSuCoDangXuLy, 0);

        const service = await request('/api/dich-vu', {
            method: 'POST',
            headers: manager,
            body: JSON.stringify({
                toaNhaId: ids.building,
                maDichVu: `P7-${marker}`,
                ten: 'Dịch vụ kiểm thử',
                donGia: 250000,
                thoiLuongPhut: 30,
            }),
        }, 201);
        ids.service = service.duLieu.id;
        const start = new Date(Date.now() + 48 * 60 * 60 * 1000).toISOString();
        const end = new Date(Date.now() + 49 * 60 * 60 * 1000).toISOString();
        const slot = await request(`/api/dich-vu/${ids.service}/khung-gio`, {
            method: 'POST',
            headers: manager,
            body: JSON.stringify({
                batDau: start,
                ketThuc: end,
                sucChua: 2,
                gioiHanMoiNguoi: 1,
            }),
        }, 201);
        ids.serviceSlot = slot.duLieu.id;
        await request(`/api/dich-vu/${ids.service}/dat-cho`, {
            method: 'POST',
            headers: tenant,
            body: JSON.stringify({ khungGioId: ids.serviceSlot, soLuong: 2 }),
        }, 409);
        const booking = await request(`/api/dich-vu/${ids.service}/dat-cho`, {
            method: 'POST',
            headers: tenant,
            body: JSON.stringify({ khungGioId: ids.serviceSlot }),
        }, 201);
        ids.bookings.push(booking.duLieu.id);
        assert.equal(booking.duLieu.thanhTien, '250000.00');
        await request(`/api/dich-vu/${ids.service}/dat-cho`, {
            method: 'POST',
            headers: tenant,
            body: JSON.stringify({ khungGioId: ids.serviceSlot }),
        }, 409);
        const otherBooking = await request(`/api/dich-vu/${ids.service}/dat-cho`, {
            method: 'POST',
            headers: tenant2,
            body: JSON.stringify({ khungGioId: ids.serviceSlot }),
        }, 201);
        ids.bookings.push(otherBooking.duLieu.id);
        const history = await request('/api/dat-dich-vu', { headers: tenant });
        assert.ok(history.duLieu.some((item) => item.id === booking.duLieu.id));
        await request(`/api/dat-dich-vu/${booking.duLieu.id}`, { method: 'DELETE', headers: tenant }, 204);
    } finally {
        await new Promise((resolve) => server.close(resolve));
        if (ids.bookings.length) {
            await truyVan('DELETE FROM dat_dich_vu WHERE id = ANY($1::int[])', [ids.bookings]);
        }
        if (ids.service) await truyVan('DELETE FROM dich_vu WHERE id = $1', [ids.service]);
        if (ids.invoice) await truyVan('DELETE FROM hoa_don_phi WHERE id = $1', [ids.invoice]);
        if (ids.contracts.length) {
            await truyVan('ALTER TABLE hop_dong_tai_lieu DISABLE TRIGGER trg_immutable_confirmed_contract_pdf');
            try {
                await truyVan('DELETE FROM hop_dong_thue WHERE id = ANY($1::int[])', [ids.contracts]);
            } finally {
                await truyVan('ALTER TABLE hop_dong_tai_lieu ENABLE TRIGGER trg_immutable_confirmed_contract_pdf');
            }
        }
        if (ids.fee) await truyVan('DELETE FROM khoan_phi WHERE id = $1', [ids.fee]);
        if (ids.apartments.length) {
            await truyVan('DELETE FROM cu_dan WHERE can_ho_id = ANY($1::int[])', [ids.apartments]);
            await truyVan('DELETE FROM can_ho WHERE id = ANY($1::int[])', [ids.apartments]);
        }
        if (ids.building) await truyVan('DELETE FROM toa_nha WHERE id = $1', [ids.building]);
        if (ids.users.length) {
            await truyVan('DELETE FROM nguoi_dung WHERE id = ANY($1::int[])', [ids.users.map((user) => user.id)]);
        }
        await pool.end();
    }
});
