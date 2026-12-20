const express = require('express');
const { pool, truyVan } = require('../db');
const { xacThuc, choPhep } = require('../middleware/auth');
const { validateBody } = require('../middleware/validate');
const {
    validateNotification,
    validateReportFilters,
    validateNotificationId,
} = require('../validators/notifications');

const router = express.Router();

function validateFilters(req, res, next) {
    const errors = validateReportFilters(req.query);
    if (errors.length > 0) {
        return res.status(400).json({ thanhCong: false, loi: 'Bộ lọc không hợp lệ', chiTiet: errors });
    }
    next();
}

function addReportFilters(params, query, buildingColumn, dateExpression) {
    const conditions = [];
    if (query.thang !== undefined) {
        params.push(query.thang);
        conditions.push(`to_char(${dateExpression}, 'YYYY-MM') = $${params.length}`);
    }
    if (query.toaNhaId !== undefined) {
        params.push(Number(query.toaNhaId));
        conditions.push(`${buildingColumn} = $${params.length}`);
    }
    return conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
}

function mapNotification(row) {
    return {
        id: row.id,
        tieuDe: row.tieu_de,
        noiDung: row.noi_dung,
        phamVi: row.pham_vi,
        toaNhaId: row.toa_nha_id,
        canHoId: row.can_ho_id,
        taoLuc: row.tao_luc,
        daDocLuc: row.da_doc_luc || null,
        soNguoiNhan: row.so_nguoi_nhan === undefined ? undefined : row.so_nguoi_nhan,
    };
}

router.use(xacThuc);

router.post('/thong-bao', choPhep('QUAN_LY'), validateBody(validateNotification), async (req, res, next) => {
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        let scopeValid;
        if (req.body.phamVi === 'TOA_NHA') {
            scopeValid = await client.query('SELECT id FROM toa_nha WHERE id = $1 FOR SHARE', [req.body.toaNhaId]);
        } else if (req.body.phamVi === 'CAN_HO') {
            scopeValid = await client.query('SELECT id, toa_nha_id FROM can_ho WHERE id = $1 FOR SHARE', [req.body.canHoId]);
        }
        if (scopeValid && scopeValid.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(404).json({
                thanhCong: false,
                loi: req.body.phamVi === 'TOA_NHA' ? 'Không tìm thấy tòa nhà' : 'Không tìm thấy căn hộ',
            });
        }
        if (req.body.phamVi === 'CAN_HO'
            && req.body.toaNhaId !== undefined
            && Number(req.body.toaNhaId) !== scopeValid.rows[0].toa_nha_id) {
            await client.query('ROLLBACK');
            return res.status(400).json({ thanhCong: false, loi: 'Căn hộ không thuộc tòa nhà đã chọn' });
        }

        const notification = await client.query(
            `INSERT INTO thong_bao
             (nguoi_dung_tao, tieu_de, noi_dung, pham_vi, toa_nha_id, can_ho_id)
             VALUES ($1, $2, $3, $4, $5, $6)
             RETURNING id, tieu_de, noi_dung, pham_vi, toa_nha_id, can_ho_id, tao_luc`,
            [
                req.nguoiDung.id,
                req.body.tieuDe.trim(),
                req.body.noiDung.trim(),
                req.body.phamVi,
                req.body.phamVi === 'TOA_NHA' ? req.body.toaNhaId : null,
                req.body.phamVi === 'CAN_HO' ? req.body.canHoId : null,
            ],
        );
        const created = notification.rows[0];
        const recipients = await client.query(
            `INSERT INTO thong_bao_nguoi_nhan (thong_bao_id, nguoi_dung_id)
             SELECT $1, cd.nguoi_dung_id
             FROM cu_dan cd
             JOIN can_ho c ON c.id = cd.can_ho_id
             WHERE cd.bat_dau <= CURRENT_DATE
               AND (cd.ket_thuc IS NULL OR cd.ket_thuc >= CURRENT_DATE)
               AND (
                   $2::varchar = 'TOAN_KHU'
                   OR ($2::varchar = 'TOA_NHA' AND c.toa_nha_id = $3::integer)
                   OR ($2::varchar = 'CAN_HO' AND c.id = $4::integer)
               )
             ON CONFLICT (thong_bao_id, nguoi_dung_id) DO NOTHING
             RETURNING id`,
            [created.id, created.pham_vi, created.toa_nha_id, created.can_ho_id],
        );
        await client.query('COMMIT');
        res.status(201).json({
            thanhCong: true,
            duLieu: { ...mapNotification(created), soNguoiNhan: recipients.rows.length },
        });
    } catch (error) {
        await client.query('ROLLBACK');
        next(error);
    } finally {
        client.release();
    }
});

router.get('/thong-bao', async (req, res, next) => {
    try {
        let result;
        if (req.nguoiDung.vaiTro === 'CU_DAN') {
            result = await truyVan(
                `SELECT tb.*, tbn.da_doc_luc
                 FROM thong_bao_nguoi_nhan tbn
                 JOIN thong_bao tb ON tb.id = tbn.thong_bao_id
                 WHERE tbn.nguoi_dung_id = $1
                 ORDER BY tb.tao_luc DESC, tb.id DESC`,
                [req.nguoiDung.id],
            );
        } else if (req.nguoiDung.vaiTro === 'QUAN_LY') {
            result = await truyVan(
                `SELECT tb.*, COUNT(tbn.id)::int AS so_nguoi_nhan
                 FROM thong_bao tb
                 LEFT JOIN thong_bao_nguoi_nhan tbn ON tbn.thong_bao_id = tb.id
                 GROUP BY tb.id
                 ORDER BY tb.tao_luc DESC, tb.id DESC`,
            );
        } else {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền thực hiện' });
        }
        res.json({ thanhCong: true, duLieu: result.rows.map(mapNotification) });
    } catch (error) {
        next(error);
    }
});

router.patch('/thong-bao/:id/da-doc', choPhep('CU_DAN'), validateNotificationId, async (req, res, next) => {
    try {
        const result = await truyVan(
            `UPDATE thong_bao_nguoi_nhan
             SET da_doc_luc = COALESCE(da_doc_luc, NOW())
             WHERE thong_bao_id = $1 AND nguoi_dung_id = $2
             RETURNING thong_bao_id, da_doc_luc`,
            [req.params.id, req.nguoiDung.id],
        );
        if (result.rows.length === 0) {
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy thông báo trong hộp thư' });
        }
        res.json({
            thanhCong: true,
            duLieu: { id: result.rows[0].thong_bao_id, daDocLuc: result.rows[0].da_doc_luc },
        });
    } catch (error) {
        next(error);
    }
});

router.get('/bao-cao/doanh-thu', choPhep('QUAN_LY'), validateFilters, async (req, res, next) => {
    try {
        const params = [];
        const where = addReportFilters(params, req.query, 'c.toa_nha_id', 'to_date(hd.thang || \'-01\', \'YYYY-MM-DD\')');
        const result = await truyVan(
            `SELECT hd.thang, c.toa_nha_id, t.ten AS ten_toa_nha,
                    COALESCE(SUM(br.so_tien), 0)::numeric(15, 2) AS doanh_thu,
                    COUNT(DISTINCT br.id)::int AS so_giao_dich
             FROM bien_lai br
             JOIN hoa_don_phi hd ON hd.id = br.hoa_don_id
             JOIN can_ho c ON c.id = hd.can_ho_id
             JOIN toa_nha t ON t.id = c.toa_nha_id
             ${where}
             GROUP BY hd.thang, c.toa_nha_id, t.ten
             ORDER BY hd.thang DESC, c.toa_nha_id`,
            params,
        );
        res.json({
            thanhCong: true,
            duLieu: result.rows.map((row) => ({
                thang: row.thang,
                toaNhaId: row.toa_nha_id,
                tenToaNha: row.ten_toa_nha,
                doanhThu: row.doanh_thu,
                soGiaoDich: row.so_giao_dich,
            })),
        });
    } catch (error) {
        next(error);
    }
});

router.get('/bao-cao/cong-no', choPhep('QUAN_LY'), validateFilters, async (req, res, next) => {
    try {
        const params = [];
        const where = addReportFilters(params, req.query, 'c.toa_nha_id', 'to_date(hd.thang || \'-01\', \'YYYY-MM-DD\')');
        const result = await truyVan(
            `SELECT hd.thang, c.toa_nha_id, t.ten AS ten_toa_nha,
                    COUNT(*) FILTER (WHERE hd.trang_thai <> 'DA_THANH_TOAN')::int AS so_hoa_don_no,
                    COALESCE(SUM(hd.tong_tien) FILTER (WHERE hd.trang_thai <> 'DA_THANH_TOAN'), 0)::numeric(15, 2) AS tong_cong_no,
                    COUNT(*) FILTER (WHERE hd.trang_thai <> 'DA_THANH_TOAN' AND hd.han_nop < CURRENT_DATE)::int AS so_hoa_don_qua_han
             FROM hoa_don_phi hd
             JOIN can_ho c ON c.id = hd.can_ho_id
             JOIN toa_nha t ON t.id = c.toa_nha_id
             ${where}
             GROUP BY hd.thang, c.toa_nha_id, t.ten
             ORDER BY hd.thang DESC, c.toa_nha_id`,
            params,
        );
        res.json({
            thanhCong: true,
            duLieu: result.rows.map((row) => ({
                thang: row.thang,
                toaNhaId: row.toa_nha_id,
                tenToaNha: row.ten_toa_nha,
                soHoaDonNo: row.so_hoa_don_no,
                tongCongNo: row.tong_cong_no,
                soHoaDonQuaHan: row.so_hoa_don_qua_han,
            })),
        });
    } catch (error) {
        next(error);
    }
});

router.get('/bao-cao/su-co', choPhep('QUAN_LY'), validateFilters, async (req, res, next) => {
    try {
        const params = [];
        const where = addReportFilters(params, req.query, 'c.toa_nha_id', 'sc.tao_luc');
        const result = await truyVan(
            `SELECT to_char(sc.tao_luc, 'YYYY-MM') AS thang, c.toa_nha_id, t.ten AS ten_toa_nha,
                    sc.trang_thai, COUNT(*)::int AS so_luong
             FROM su_co sc
             JOIN can_ho c ON c.id = sc.can_ho_id
             JOIN toa_nha t ON t.id = c.toa_nha_id
             ${where}
             GROUP BY to_char(sc.tao_luc, 'YYYY-MM'), c.toa_nha_id, t.ten, sc.trang_thai
             ORDER BY thang DESC, c.toa_nha_id, sc.trang_thai`,
            params,
        );
        res.json({
            thanhCong: true,
            duLieu: result.rows.map((row) => ({
                thang: row.thang,
                toaNhaId: row.toa_nha_id,
                tenToaNha: row.ten_toa_nha,
                trangThai: row.trang_thai,
                soLuong: row.so_luong,
            })),
        });
    } catch (error) {
        next(error);
    }
});

router.get('/bao-cao/dich-vu', choPhep('QUAN_LY'), validateFilters, async (req, res, next) => {
    try {
        const params = [];
        const where = addReportFilters(params, req.query, 'c.toa_nha_id', 'source.created_at');
        const result = await truyVan(
            `SELECT to_char(source.created_at, 'YYYY-MM') AS thang,
                    c.toa_nha_id, t.ten AS ten_toa_nha, source.loai, source.trang_thai,
                    COUNT(*)::int AS so_luong
             FROM (
                 SELECT can_ho_id, tao_luc AS created_at, 'THANG_MAY'::varchar AS loai, trang_thai FROM dang_ky_thang_may
                 UNION ALL
                 SELECT can_ho_id, tao_luc AS created_at, 'DICH_VU'::varchar AS loai, trang_thai FROM dang_ky_dich_vu
                 UNION ALL
                 SELECT can_ho_id, tao_luc AS created_at, 'KHACH_THAM'::varchar AS loai, 'DA_DANG_KY'::varchar AS trang_thai FROM khach_tham
             ) source
             JOIN can_ho c ON c.id = source.can_ho_id
             JOIN toa_nha t ON t.id = c.toa_nha_id
             ${where}
             GROUP BY to_char(source.created_at, 'YYYY-MM'), c.toa_nha_id, t.ten, source.loai, source.trang_thai
             ORDER BY thang DESC, c.toa_nha_id, source.loai, source.trang_thai`,
            params,
        );
        res.json({
            thanhCong: true,
            duLieu: result.rows.map((row) => ({
                thang: row.thang,
                toaNhaId: row.toa_nha_id,
                tenToaNha: row.ten_toa_nha,
                loai: row.loai,
                trangThai: row.trang_thai,
                soLuong: row.so_luong,
            })),
        });
    } catch (error) {
        next(error);
    }
});

module.exports = router;
