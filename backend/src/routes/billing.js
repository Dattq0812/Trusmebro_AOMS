const express = require('express');
const { randomBytes } = require('node:crypto');
const { simulatedPaymentEnabled } = require('../config/env');
const { pool, truyVan } = require('../db');
const { xacThuc, choPhep } = require('../middleware/auth');
const { validateBody } = require('../middleware/validate');
const { readImage, uploadImage, sendImage } = require('../utils/images');
const { calculateLineAmount, loadFeeLines, canSubmitPayment } = require('../utils/billing');
const {
    validateFee,
    validateFeeUpdate,
    validateFeeQuantities,
    validateMonth,
    validateIssueInvoices,
    validatePayment,
    validateExtraLine,
    validateIdParam,
} = require('../validators/billing');

const router = express.Router();
const feeFields = `
    kp.id, kp.toa_nha_id, t.ten AS ten_toa_nha, kp.ten, kp.cach_tinh, kp.don_gia, kp.chu_ky
`;
const invoiceFields = `
    hd.id, hd.can_ho_id, c.ma_can_ho, c.toa_nha_id, t.ten AS ten_toa_nha,
    hd.thang, hd.tong_tien, hd.han_nop, hd.ngay_phat_hanh,
    invoice_view.trang_thai_hieu_luc AS trang_thai,
    hd.hop_dong_id, hd.nguon_phat_hanh, hd.cap_canh_bao, hd.so_tien_phat,
    hd.ma_canh_bao,
    invoice_view.so_ngay_qua_han,
    COALESCE((
        SELECT SUM(ct.thanh_tien)
        FROM chi_tiet_hoa_don ct
        WHERE ct.hoa_don_id = hd.id AND ct.loai_dong <> 'PHU_THU_QUA_HAN'
    ), 0)::numeric(15, 2) AS tien_goc
`;

function mapFee(row) {
    return {
        id: row.id,
        toaNhaId: row.toa_nha_id,
        tenToaNha: row.ten_toa_nha,
        ten: row.ten,
        cachTinh: row.cach_tinh,
        donGia: row.don_gia,
        chuKy: row.chu_ky,
    };
}

function mapInvoice(row) {
    return {
        id: row.id,
        canHoId: row.can_ho_id,
        maCanHo: row.ma_can_ho,
        toaNhaId: row.toa_nha_id,
        tenToaNha: row.ten_toa_nha,
        thang: row.thang,
        tongTien: row.tong_tien,
        hanNop: row.han_nop,
        ngayPhatHanh: row.ngay_phat_hanh,
        trangThai: row.trang_thai,
        hopDongId: row.hop_dong_id || null,
        nguonPhatHanh: row.nguon_phat_hanh || 'THU_CONG',
        tienGoc: row.tien_goc,
        tienPhat: row.so_tien_phat,
        soNgayQuaHan: row.so_ngay_qua_han,
        capCanhBao: row.cap_canh_bao,
        maCanhBao: row.ma_canh_bao,
    };
}

function mapPayment(row) {
    return {
        id: row.id,
        hoaDonId: row.hoa_don_id,
        nguoiDungId: row.nguoi_dung_id,
        maGiaoDich: row.ma_giao_dich,
        soTien: row.so_tien,
        phuongThuc: row.phuong_thuc,
        trangThai: row.trang_thai,
        ghiChu: row.ghi_chu,
        anhBienLai: row.anh_bien_lai && `/api/thanh-toan/${row.id}/anh-bien-lai`,
        taoLuc: row.tao_luc,
        capNhatLuc: row.cap_nhat_luc,
        duyetBoi: row.duyet_boi,
        duyetLuc: row.duyet_luc,
        thanhToanGiaLap: row.thanh_toan_gia_lap,
        ...(row.phuong_thuc === 'CHUYEN_KHOAN' ? {
            thongTinChuyenKhoan: {
                nganHang: 'Ngân hàng mẫu (không có thật)',
                soTaiKhoan: '0000000000',
                chuTaiKhoan: 'AOMS DEMO',
                noiDung: row.ma_giao_dich,
                laDuLieuMau: true,
            },
        } : {}),
    };
}

function mapReceipt(row) {
    return {
        id: row.id,
        thanhToanId: row.thanh_toan_id,
        hoaDonId: row.hoa_don_id,
        soBienLai: row.so_bien_lai,
        soTien: row.so_tien,
        phatHanhLuc: row.phat_hanh_luc,
        thanhToanGiaLap: row.thanh_toan_gia_lap === true,
    };
}

async function loadInvoiceDetails(id) {
    const invoice = await truyVan(
        `SELECT ${invoiceFields}
         FROM hoa_don_phi hd
         JOIN can_ho c ON c.id = hd.can_ho_id
         JOIN toa_nha t ON t.id = c.toa_nha_id
         JOIN v_hoa_don_phi_thuc_te invoice_view ON invoice_view.id = hd.id
         WHERE hd.id = $1`,
        [id],
    );
    if (invoice.rows.length === 0) {
        return null;
    }
    const details = await truyVan(
        `SELECT id, khoan_phi_id, ten_khoan, so_luong, don_gia, thanh_tien, loai_dong
         FROM chi_tiet_hoa_don
         WHERE hoa_don_id = $1
         ORDER BY id`,
        [id],
    );
    return {
        ...mapInvoice(invoice.rows[0]),
        chiTiet: details.rows.map((row) => ({
            id: row.id,
            khoanPhiId: row.khoan_phi_id,
            tenKhoan: row.ten_khoan,
            soLuong: row.so_luong,
            donGia: row.don_gia,
            thanhTien: row.thanh_tien,
            loaiDong: row.loai_dong,
        })),
    };
}

/**
 * Khóa hóa đơn, chạy `change` rồi tính lại tổng tiền. Chỉ sửa được khi hóa đơn còn chưa thanh toán:
 * cư dân đang trả hoặc đã trả đúng số tiền cũ, còn hóa đơn quá hạn thì phụ thu đã tính trên số đó.
 */
async function changeInvoiceLines(req, res, next, change) {
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        const invoice = await client.query(
            `SELECT invoice_view.trang_thai_hieu_luc AS trang_thai
             FROM hoa_don_phi hd
             JOIN v_hoa_don_phi_thuc_te invoice_view ON invoice_view.id = hd.id
             WHERE hd.id = $1
             FOR UPDATE OF hd`,
            [req.params.id],
        );
        if (invoice.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy hóa đơn' });
        }
        if (invoice.rows[0].trang_thai !== 'CHUA_THANH_TOAN') {
            await client.query('ROLLBACK');
            return res.status(409).json({
                thanhCong: false,
                loi: 'Chỉ sửa được hóa đơn chưa thanh toán và chưa quá hạn',
            });
        }
        if (!await change(client)) {
            await client.query('ROLLBACK');
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy khoản phát sinh' });
        }
        await client.query(
            `UPDATE hoa_don_phi
             SET tong_tien = (
                 SELECT COALESCE(SUM(thanh_tien), 0)
                 FROM chi_tiet_hoa_don WHERE hoa_don_id = $1
             )
             WHERE id = $1`,
            [req.params.id],
        );
        await client.query('COMMIT');
        return res.status(req.method === 'POST' ? 201 : 200).json({
            thanhCong: true,
            duLieu: await loadInvoiceDetails(req.params.id),
        });
    } catch (error) {
        await client.query('ROLLBACK');
        return next(error);
    } finally {
        client.release();
    }
}

async function residentCanAccessInvoice(userId, invoiceId) {
    const result = await truyVan(
        `SELECT 1
         FROM hoa_don_phi hd
         JOIN cu_dan cd ON cd.can_ho_id = hd.can_ho_id
         WHERE hd.id = $1 AND cd.nguoi_dung_id = $2
           AND cd.bat_dau <= CURRENT_DATE
           AND (cd.ket_thuc IS NULL OR cd.ket_thuc >= CURRENT_DATE)`,
        [invoiceId, userId],
    );
    return result.rows.length > 0;
}

router.use(xacThuc);

router.get('/khoan-phi', async (req, res, next) => {
    try {
        const params = [];
        let where = '';
        if (req.nguoiDung.vaiTro === 'CU_DAN') {
            params.push(req.nguoiDung.id);
            where = `WHERE EXISTS (
                SELECT 1 FROM cu_dan cd
                JOIN can_ho c2 ON c2.id = cd.can_ho_id
                WHERE cd.nguoi_dung_id = $1
                  AND cd.bat_dau <= CURRENT_DATE
                  AND (cd.ket_thuc IS NULL OR cd.ket_thuc >= CURRENT_DATE)
                  AND c2.toa_nha_id = kp.toa_nha_id
            )`;
        } else if (req.nguoiDung.vaiTro !== 'QUAN_LY') {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền thực hiện' });
        }
        const result = await truyVan(
            `SELECT ${feeFields}
             FROM khoan_phi kp
             JOIN toa_nha t ON t.id = kp.toa_nha_id
             ${where}
             ORDER BY kp.toa_nha_id, kp.id`,
            params,
        );
        res.json({ thanhCong: true, duLieu: result.rows.map(mapFee) });
    } catch (error) {
        next(error);
    }
});

router.post('/khoan-phi', choPhep('QUAN_LY'), validateBody(validateFee), async (req, res, next) => {
    try {
        const result = await truyVan(
            `INSERT INTO khoan_phi (toa_nha_id, ten, cach_tinh, don_gia, chu_ky)
             VALUES ($1, $2, $3, $4, $5)
             RETURNING id`,
            [req.body.toaNhaId, req.body.ten.trim(), req.body.cachTinh, req.body.donGia, req.body.chuKy || 'THANG'],
        );
        const fee = await truyVan(
            `SELECT ${feeFields}
             FROM khoan_phi kp JOIN toa_nha t ON t.id = kp.toa_nha_id
             WHERE kp.id = $1`,
            [result.rows[0].id],
        );
        res.status(201).json({ thanhCong: true, duLieu: mapFee(fee.rows[0]) });
    } catch (error) {
        if (error.code === '23503') {
            return res.status(400).json({ thanhCong: false, loi: 'Tòa nhà không tồn tại' });
        }
        next(error);
    }
});

router.patch('/khoan-phi/:id', choPhep('QUAN_LY'), validateIdParam('id', 'ID khoản phí không hợp lệ'), validateBody(validateFeeUpdate), async (req, res, next) => {
    const allowedFields = { ten: 'ten', cachTinh: 'cach_tinh', donGia: 'don_gia', chuKy: 'chu_ky' };
    const fields = [];
    const values = [];
    for (const [field, column] of Object.entries(allowedFields)) {
        if (req.body[field] !== undefined) {
            values.push(typeof req.body[field] === 'string' ? req.body[field].trim() : req.body[field]);
            fields.push(`${column} = $${values.length}`);
        }
    }
    values.push(req.params.id);
    try {
        const result = await truyVan(
            `UPDATE khoan_phi SET ${fields.join(', ')}
             WHERE id = $${values.length}
             RETURNING id`,
            values,
        );
        if (result.rows.length === 0) {
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy khoản phí' });
        }
        const fee = await truyVan(
            `SELECT ${feeFields}
             FROM khoan_phi kp JOIN toa_nha t ON t.id = kp.toa_nha_id
             WHERE kp.id = $1`,
            [req.params.id],
        );
        res.json({ thanhCong: true, duLieu: mapFee(fee.rows[0]) });
    } catch (error) {
        next(error);
    }
});

const feeIdParam = validateIdParam('id', 'ID khoản phí không hợp lệ');

async function loadQuantityFee(id, res) {
    const fee = (await truyVan('SELECT id, toa_nha_id, cach_tinh FROM khoan_phi WHERE id = $1', [id])).rows[0];
    if (!fee) {
        res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy khoản phí' });
    } else if (fee.cach_tinh !== 'THEO_SO_LUONG') {
        res.status(409).json({ thanhCong: false, loi: 'Khoản phí này không tính theo số lượng' });
    } else {
        return fee;
    }
    return null;
}

/** Mọi căn của tòa nhà; tuThang là tháng của số đang dùng (null = chưa nhập). */
async function listFeeQuantities(fee, month) {
    const result = await truyVan(
        `SELECT c.id AS "canHoId", c.ma_can_ho AS "maCanHo", sl.so_luong AS "soLuong", sl.thang AS "tuThang",
                EXISTS (SELECT 1 FROM hoa_don_phi hd WHERE hd.can_ho_id = c.id AND hd.thang = $3) AS "daPhatHanh"
         FROM can_ho c
         LEFT JOIN LATERAL (
             SELECT so_luong, thang FROM so_luong_phi
             WHERE khoan_phi_id = $1 AND can_ho_id = c.id AND thang <= $3
             ORDER BY thang DESC LIMIT 1
         ) sl ON TRUE
         WHERE c.toa_nha_id = $2
         ORDER BY c.ma_can_ho`,
        [fee.id, fee.toa_nha_id, month],
    );
    return result.rows;
}

router.get('/khoan-phi/:id/so-luong', choPhep('QUAN_LY'), feeIdParam, async (req, res, next) => {
    try {
        if (!validateMonth(req.query.thang)) {
            return res.status(400).json({ thanhCong: false, loi: 'Tháng phải có định dạng YYYY-MM' });
        }
        const fee = await loadQuantityFee(req.params.id, res);
        if (!fee) return;
        res.json({ thanhCong: true, duLieu: await listFeeQuantities(fee, req.query.thang) });
    } catch (error) {
        next(error);
    }
});

router.put('/khoan-phi/:id/so-luong', choPhep('QUAN_LY'), feeIdParam, validateBody(validateFeeQuantities), async (req, res, next) => {
    try {
        const fee = await loadQuantityFee(req.params.id, res);
        if (!fee) return;
        const ids = req.body.soLuong.map((item) => item.canHoId);
        const found = await truyVan(
            'SELECT COUNT(*)::int AS count FROM can_ho WHERE toa_nha_id = $1 AND id = ANY($2::int[])',
            [fee.toa_nha_id, ids],
        );
        if (found.rows[0].count !== ids.length) {
            return res.status(400).json({ thanhCong: false, loi: 'Có căn hộ không thuộc tòa nhà của khoản phí' });
        }
        await truyVan(
            `INSERT INTO so_luong_phi (khoan_phi_id, can_ho_id, thang, so_luong)
             SELECT $1, item.can_ho_id, $2, item.so_luong
             FROM UNNEST($3::int[], $4::numeric[]) AS item(can_ho_id, so_luong)
             ON CONFLICT (khoan_phi_id, can_ho_id, thang) DO UPDATE SET so_luong = EXCLUDED.so_luong`,
            [fee.id, req.body.thang, ids, req.body.soLuong.map((item) => item.soLuong)],
        );
        res.json({ thanhCong: true, duLieu: await listFeeQuantities(fee, req.body.thang) });
    } catch (error) {
        next(error);
    }
});

router.post('/hoa-don/phat-hanh', choPhep('QUAN_LY'), validateBody(validateIssueInvoices), async (req, res, next) => {
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        const apartmentQuery = req.body.canHoId
            ? 'SELECT id, toa_nha_id, dien_tich FROM can_ho WHERE id = $1 FOR UPDATE'
            : 'SELECT id, toa_nha_id, dien_tich FROM can_ho ORDER BY id FOR UPDATE';
        const apartments = await client.query(apartmentQuery, req.body.canHoId ? [req.body.canHoId] : []);
        if (req.body.canHoId && apartments.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy căn hộ' });
        }

        const created = [];
        for (const apartment of apartments.rows) {
            const existing = await client.query(
                'SELECT id FROM hoa_don_phi WHERE can_ho_id = $1 AND thang = $2',
                [apartment.id, req.body.thang],
            );
            if (existing.rows.length > 0) {
                continue;
            }
            const lines = await loadFeeLines(client, {
                id: apartment.id,
                toaNhaId: apartment.toa_nha_id,
                dienTich: apartment.dien_tich,
            }, req.body.thang);
            if (lines.length === 0) {
                if (req.body.canHoId) {
                    await client.query('ROLLBACK');
                    return res.status(400).json({
                        thanhCong: false,
                        loi: 'Tòa nhà chưa có khoản phí hoặc căn hộ chưa nhập số lượng',
                    });
                }
                continue;
            }
            const invoice = await client.query(
                `INSERT INTO hoa_don_phi (can_ho_id, thang, tong_tien, han_nop, trang_thai)
                 VALUES ($1, $2, 0, $3, 'CHUA_THANH_TOAN')
                 RETURNING id`,
                [apartment.id, req.body.thang, req.body.hanNop],
            );
            for (const { fee, quantity, amount } of lines) {
                await client.query(
                    `INSERT INTO chi_tiet_hoa_don
                     (hoa_don_id, khoan_phi_id, ten_khoan, so_luong, don_gia, thanh_tien)
                     VALUES ($1, $2, $3, $4, $5, $6)`,
                    [invoice.rows[0].id, fee.id, fee.ten, quantity, fee.don_gia, amount],
                );
            }
            const total = await client.query(
                `UPDATE hoa_don_phi
                 SET tong_tien = (
                     SELECT COALESCE(SUM(thanh_tien), 0)
                     FROM chi_tiet_hoa_don WHERE hoa_don_id = $1
                 )
                 WHERE id = $1
                 RETURNING id, can_ho_id, thang, tong_tien, han_nop, trang_thai`,
                [invoice.rows[0].id],
            );
            created.push(total.rows[0]);
        }
        await client.query('COMMIT');
        res.status(201).json({
            thanhCong: true,
            duLieu: { soLuong: created.length, hoaDon: created },
        });
    } catch (error) {
        await client.query('ROLLBACK');
        if (error.code === '23505') {
            return res.status(409).json({ thanhCong: false, loi: 'Hóa đơn của căn hộ và tháng đã tồn tại' });
        }
        next(error);
    } finally {
        client.release();
    }
});

router.get('/hoa-don', async (req, res, next) => {
    try {
        const params = [];
        let where = '';
        if (req.nguoiDung.vaiTro === 'CU_DAN') {
            params.push(req.nguoiDung.id);
            where = `WHERE EXISTS (
                SELECT 1 FROM cu_dan cd
                WHERE cd.can_ho_id = hd.can_ho_id AND cd.nguoi_dung_id = $1
                  AND cd.bat_dau <= CURRENT_DATE
                  AND (cd.ket_thuc IS NULL OR cd.ket_thuc >= CURRENT_DATE)
            )`;
        } else if (req.nguoiDung.vaiTro !== 'QUAN_LY') {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền thực hiện' });
        }
        if (req.query.thang !== undefined) {
            if (!/^\d{4}-(0[1-9]|1[0-2])$/.test(req.query.thang)) {
                return res.status(400).json({ thanhCong: false, loi: 'Tháng không hợp lệ' });
            }
            params.push(req.query.thang);
            where += `${where ? ' AND' : 'WHERE'} hd.thang = $${params.length}`;
        }
        const result = await truyVan(
            `SELECT ${invoiceFields}
             FROM hoa_don_phi hd
             JOIN can_ho c ON c.id = hd.can_ho_id
             JOIN toa_nha t ON t.id = c.toa_nha_id
                 JOIN v_hoa_don_phi_thuc_te invoice_view ON invoice_view.id = hd.id
             ${where}
             ORDER BY hd.thang DESC, hd.id DESC`,
            params,
        );
        res.json({ thanhCong: true, duLieu: result.rows.map(mapInvoice) });
    } catch (error) {
        next(error);
    }
});

router.get('/hoa-don/:id', validateIdParam('id', 'ID hóa đơn không hợp lệ'), async (req, res, next) => {
    try {
        const invoice = await loadInvoiceDetails(req.params.id);
        if (!invoice) {
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy hóa đơn' });
        }
        if (req.nguoiDung.vaiTro === 'CU_DAN' && !await residentCanAccessInvoice(req.nguoiDung.id, req.params.id)) {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền thực hiện' });
        }
        if (!['CU_DAN', 'QUAN_LY'].includes(req.nguoiDung.vaiTro)) {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền thực hiện' });
        }
        res.json({ thanhCong: true, duLieu: invoice });
    } catch (error) {
        next(error);
    }
});

router.post(
    '/hoa-don/:id/khoan-phat-sinh',
    choPhep('QUAN_LY'),
    validateIdParam('id', 'ID hóa đơn không hợp lệ'),
    validateBody(validateExtraLine),
    (req, res, next) => changeInvoiceLines(req, res, next, async (client) => {
        const { tenKhoan, soLuong, donGia } = req.body;
        const line = await client.query(
            `INSERT INTO chi_tiet_hoa_don
             (hoa_don_id, khoan_phi_id, ten_khoan, so_luong, don_gia, thanh_tien, loai_dong)
             VALUES ($1, NULL, $2, $3, $4, $5, 'PHI_PHAT_SINH')`,
            [req.params.id, tenKhoan.trim(), soLuong, donGia, calculateLineAmount(soLuong, donGia)],
        );
        return line.rowCount === 1;
    }),
);

router.delete(
    '/hoa-don/:id/khoan-phat-sinh/:khoanId',
    choPhep('QUAN_LY'),
    validateIdParam('id', 'ID hóa đơn không hợp lệ'),
    validateIdParam('khoanId', 'ID khoản phát sinh không hợp lệ'),
    (req, res, next) => changeInvoiceLines(req, res, next, async (client) => {
        const line = await client.query(
            `DELETE FROM chi_tiet_hoa_don
             WHERE id = $1 AND hoa_don_id = $2 AND loai_dong = 'PHI_PHAT_SINH'`,
            [req.params.khoanId, req.params.id],
        );
        return line.rowCount === 1;
    }),
);

router.post('/thanh-toan', choPhep('CU_DAN'), validateBody(validatePayment), async (req, res, next) => {
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        const invoice = await client.query(
            `SELECT hd.id, hd.tong_tien, invoice_view.trang_thai_hieu_luc AS trang_thai
             FROM hoa_don_phi hd
             JOIN v_hoa_don_phi_thuc_te invoice_view ON invoice_view.id = hd.id
             JOIN cu_dan cd ON cd.can_ho_id = hd.can_ho_id
             WHERE hd.id = $1 AND cd.nguoi_dung_id = $2
               AND cd.bat_dau <= CURRENT_DATE
               AND (cd.ket_thuc IS NULL OR cd.ket_thuc >= CURRENT_DATE)
             FOR UPDATE OF hd`,
            [req.body.hoaDonId, req.nguoiDung.id],
        );
        if (invoice.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy hóa đơn' });
        }
        if (invoice.rows[0].trang_thai === 'DA_THANH_TOAN') {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Hóa đơn đã được thanh toán' });
        }
        if (!canSubmitPayment(invoice.rows[0].trang_thai)) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Hóa đơn hiện chưa thể tạo yêu cầu thanh toán' });
        }
        if (Number(invoice.rows[0].tong_tien) !== req.body.soTien) {
            await client.query('ROLLBACK');
            return res.status(400).json({ thanhCong: false, loi: 'Số tiền thanh toán không khớp hóa đơn' });
        }
        const pending = await client.query(
            `SELECT 1 FROM thanh_toan
             WHERE hoa_don_id = $1 AND trang_thai IN ('CHO_DUYET', 'CHO_XAC_NHAN', 'DA_DUYET')
             FOR UPDATE`,
            [req.body.hoaDonId],
        );
        if (pending.rows.length > 0) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Hóa đơn đang có giao dịch thanh toán hiệu lực' });
        }
        const payment = await client.query(
            `INSERT INTO thanh_toan
             (hoa_don_id, nguoi_dung_id, ma_giao_dich, so_tien, phuong_thuc, trang_thai, ghi_chu, thanh_toan_gia_lap)
             VALUES ($1, $2, $3, $4, $5, 'CHO_XAC_NHAN', $6, $7)
             RETURNING *`,
            [
                req.body.hoaDonId,
                req.nguoiDung.id,
                req.body.phuongThuc === 'CHUYEN_KHOAN' ? `AOMS-${randomBytes(10).toString('hex')}` : req.body.maGiaoDich.trim(),
                req.body.soTien,
                req.body.phuongThuc,
                req.body.ghiChu || null,
                req.body.phuongThuc === 'CHUYEN_KHOAN' && simulatedPaymentEnabled,
            ],
        );
        await client.query('COMMIT');
        const data = mapPayment(payment.rows[0]);
        if (req.body.phuongThuc === 'CHUYEN_KHOAN') {
            data.thongTinChuyenKhoan = {
                nganHang: 'Ngân hàng mẫu',
                soTaiKhoan: '0000000000',
                chuTaiKhoan: 'AOMS DEMO',
                noiDung: payment.rows[0].ma_giao_dich,
                laDuLieuMau: true,
            };
        }
        res.status(201).json({ thanhCong: true, duLieu: data });
    } catch (error) {
        await client.query('ROLLBACK');
        if (error.code === '23505') {
            return res.status(409).json({ thanhCong: false, loi: 'Mã giao dịch đã tồn tại hoặc hóa đơn đang có giao dịch thanh toán hiệu lực' });
        }
        next(error);
    } finally {
        client.release();
    }
});

router.get('/thanh-toan', async (req, res, next) => {
    try {
        const params = [];
        let where = '';
        if (req.nguoiDung.vaiTro === 'CU_DAN') {
            params.push(req.nguoiDung.id);
            where = 'WHERE tt.nguoi_dung_id = $1';
        } else if (req.nguoiDung.vaiTro === 'QUAN_LY') {
            if (req.query.trangThai !== undefined) {
                if (!['CHO_DUYET', 'CHO_XAC_NHAN', 'DA_DUYET', 'TU_CHOI', 'THAT_BAI'].includes(req.query.trangThai)) {
                    return res.status(400).json({ thanhCong: false, loi: 'Trạng thái thanh toán không hợp lệ' });
                }
                params.push(req.query.trangThai);
                where = 'WHERE tt.trang_thai = $1';
            }
        } else {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền thực hiện' });
        }
        const result = await truyVan(
            `SELECT tt.*
             FROM thanh_toan tt
             ${where}
             ORDER BY tt.tao_luc DESC`,
            params,
        );
        res.json({ thanhCong: true, duLieu: result.rows.map(mapPayment) });
    } catch (error) {
        next(error);
    }
});

async function resolvePayment(req, res, next, status) {
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        const payment = await client.query(
            `SELECT tt.*, hd.tong_tien AS hoa_don_tong_tien, hd.trang_thai AS hoa_don_trang_thai
             FROM thanh_toan tt
             JOIN hoa_don_phi hd ON hd.id = tt.hoa_don_id
             WHERE tt.id = $1
             FOR UPDATE OF tt, hd`,
            [req.params.id],
        );
        if (payment.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy giao dịch' });
        }
        const row = payment.rows[0];
        if (row.thanh_toan_gia_lap && status === 'DA_DUYET') {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Giao dịch giả lập chỉ được xác nhận bởi cư dân' });
        }
        if (!['CHO_DUYET', 'CHO_XAC_NHAN'].includes(row.trang_thai)) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Giao dịch không ở trạng thái chờ duyệt' });
        }
        const updated = await client.query(
            `UPDATE thanh_toan
             SET trang_thai = $1, duyet_boi = $2, duyet_luc = NOW(), cap_nhat_luc = NOW()
             WHERE id = $3
             RETURNING *`,
            [status, req.nguoiDung.id, req.params.id],
        );
        let receipt = null;
        if (status === 'DA_DUYET') {
            await client.query(
                `UPDATE hoa_don_phi
                 SET trang_thai = 'DA_THANH_TOAN'
                 WHERE id = $1`,
                [row.hoa_don_id],
            );
            const receiptResult = await client.query(
                `INSERT INTO bien_lai (thanh_toan_id, hoa_don_id, so_bien_lai, so_tien)
                 VALUES ($1, $2, $3, $4)
                 RETURNING *`,
                [
                    row.id,
                    row.hoa_don_id,
                    `BL-${new Date().toISOString().slice(0, 10).replace(/-/g, '')}-${row.id}`,
                    row.so_tien,
                ],
            );
            receipt = mapReceipt({ ...receiptResult.rows[0], thanh_toan_gia_lap: row.thanh_toan_gia_lap });
        }
        await client.query('COMMIT');
        res.json({
            thanhCong: true,
            duLieu: { thanhToan: mapPayment(updated.rows[0]), bienLai: receipt },
        });
    } catch (error) {
        await client.query('ROLLBACK');
        next(error);
    } finally {
        client.release();
    }
}

router.patch('/thanh-toan/:id/duyet', choPhep('QUAN_LY'), validateIdParam('id', 'ID giao dịch không hợp lệ'), (req, res, next) => resolvePayment(req, res, next, 'DA_DUYET'));
router.patch('/thanh-toan/:id/tu-choi', choPhep('QUAN_LY'), validateIdParam('id', 'ID giao dịch không hợp lệ'), (req, res, next) => resolvePayment(req, res, next, 'TU_CHOI'));

const paymentIdParam = validateIdParam('id', 'ID giao dịch không hợp lệ');

router.patch('/thanh-toan/:id/xac-nhan-gia-lap', choPhep('CU_DAN'), paymentIdParam, async (req, res, next) => {
    if (!simulatedPaymentEnabled) {
        return res.status(403).json({ thanhCong: false, loi: 'Chế độ thanh toán giả lập chưa được bật' });
    }
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        const result = await client.query(
            `SELECT tt.* FROM thanh_toan tt
             JOIN hoa_don_phi hd ON hd.id = tt.hoa_don_id
             WHERE tt.id = $1 AND tt.nguoi_dung_id = $2
               AND EXISTS (SELECT 1 FROM cu_dan cd
                   WHERE cd.can_ho_id = hd.can_ho_id AND cd.nguoi_dung_id = $2
                     AND cd.bat_dau <= CURRENT_DATE
                     AND (cd.ket_thuc IS NULL OR cd.ket_thuc >= CURRENT_DATE))
             FOR UPDATE OF tt, hd`,
            [req.params.id, req.nguoiDung.id],
        );
        const row = result.rows[0];
        if (!row) {
            await client.query('ROLLBACK');
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy giao dịch' });
        }
        if (!row.thanh_toan_gia_lap || !['CHO_XAC_NHAN', 'DA_DUYET'].includes(row.trang_thai)) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Giao dịch không thể xác nhận giả lập' });
        }
        let updated = row;
        if (row.trang_thai === 'CHO_XAC_NHAN') {
            updated = (await client.query(
                `UPDATE thanh_toan SET trang_thai = 'DA_DUYET', duyet_luc = NOW()
                 WHERE id = $1 RETURNING *`, [row.id],
            )).rows[0];
            await client.query(
                `INSERT INTO bien_lai (thanh_toan_id, hoa_don_id, so_bien_lai, so_tien)
                 VALUES ($1, $2, $3, $4)`,
                [row.id, row.hoa_don_id, `BL-DEMO-${row.id}`, row.so_tien],
            );
        }
        const receipt = await client.query('SELECT * FROM bien_lai WHERE thanh_toan_id = $1', [row.id]);
        if (receipt.rows.length !== 1) {
            throw new Error('Giao dịch giả lập đã duyệt nhưng thiếu biên lai');
        }
        await client.query('COMMIT');
        res.json({ thanhCong: true, duLieu: {
            thanhToan: mapPayment(updated),
            bienLai: mapReceipt({ ...receipt.rows[0], thanh_toan_gia_lap: true }),
        } });
    } catch (error) {
        await client.query('ROLLBACK');
        next(error);
    } finally {
        client.release();
    }
});

router.put('/thanh-toan/:id/anh-bien-lai', choPhep('CU_DAN'), paymentIdParam, readImage, async (req, res, next) => {
    try {
        const payment = (await truyVan(
            'SELECT id, trang_thai FROM thanh_toan WHERE id = $1 AND nguoi_dung_id = $2',
            [req.params.id, req.nguoiDung.id],
        )).rows[0];
        if (!payment) {
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy giao dịch' });
        }
        if (!['CHO_DUYET', 'CHO_XAC_NHAN'].includes(payment.trang_thai)) {
            return res.status(409).json({ thanhCong: false, loi: 'Giao dịch đã được xử lý, không đổi ảnh được nữa' });
        }
        const path = `bien-lai/${payment.id}`;
        await uploadImage(path, req);
        const updated = await truyVan(
            'UPDATE thanh_toan SET anh_bien_lai = $1 WHERE id = $2 RETURNING *',
            [path, payment.id],
        );
        res.json({ thanhCong: true, duLieu: mapPayment(updated.rows[0]) });
    } catch (error) {
        next(error);
    }
});

router.get('/thanh-toan/:id/anh-bien-lai', choPhep('QUAN_LY', 'CU_DAN'), paymentIdParam, async (req, res, next) => {
    try {
        const payment = (await truyVan(
            'SELECT nguoi_dung_id, anh_bien_lai FROM thanh_toan WHERE id = $1',
            [req.params.id],
        )).rows[0];
        if (!payment || !payment.anh_bien_lai
            || (req.nguoiDung.vaiTro === 'CU_DAN' && payment.nguoi_dung_id !== req.nguoiDung.id)) {
            return res.status(404).json({ thanhCong: false, loi: 'Giao dịch không có ảnh biên lai' });
        }
        await sendImage(payment.anh_bien_lai, res);
    } catch (error) {
        next(error);
    }
});

router.get('/hoa-don/:id/bien-lai', validateIdParam('id', 'ID hóa đơn không hợp lệ'), async (req, res, next) => {
    try {
        const result = await truyVan(
            `SELECT br.*, tt.thanh_toan_gia_lap
             FROM bien_lai br
             JOIN thanh_toan tt ON tt.id = br.thanh_toan_id
             JOIN hoa_don_phi hd ON hd.id = br.hoa_don_id
             WHERE br.hoa_don_id = $1`,
            [req.params.id],
        );
        if (result.rows.length === 0) {
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy biên lai' });
        }
        if (req.nguoiDung.vaiTro === 'CU_DAN' && !await residentCanAccessInvoice(req.nguoiDung.id, req.params.id)) {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền thực hiện' });
        }
        res.json({ thanhCong: true, duLieu: mapReceipt(result.rows[0]) });
    } catch (error) {
        next(error);
    }
});

router.get('/cong-no', async (req, res, next) => {
    try {
        const params = [];
        let where = `WHERE invoice_view.trang_thai_hieu_luc <> 'DA_THANH_TOAN'`;
        if (req.nguoiDung.vaiTro === 'CU_DAN') {
            params.push(req.nguoiDung.id);
            where += ` AND EXISTS (
                SELECT 1 FROM cu_dan cd
                WHERE cd.can_ho_id = hd.can_ho_id AND cd.nguoi_dung_id = $1
                  AND cd.bat_dau <= CURRENT_DATE
                  AND (cd.ket_thuc IS NULL OR cd.ket_thuc >= CURRENT_DATE)
            )`;
        } else if (req.nguoiDung.vaiTro !== 'QUAN_LY') {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền thực hiện' });
        }
        const result = await truyVan(
            `SELECT ${invoiceFields},
                    invoice_view.trang_thai_hieu_luc AS trang_thai_cong_no
             FROM hoa_don_phi hd
             JOIN can_ho c ON c.id = hd.can_ho_id
             JOIN toa_nha t ON t.id = c.toa_nha_id
             JOIN v_hoa_don_phi_thuc_te invoice_view ON invoice_view.id = hd.id
             ${where}
             ORDER BY hd.han_nop, hd.id`,
            params,
        );
        res.json({
            thanhCong: true,
            duLieu: result.rows.map((row) => ({ ...mapInvoice(row), trangThai: row.trang_thai_cong_no })),
        });
    } catch (error) {
        next(error);
    }
});

module.exports = router;
