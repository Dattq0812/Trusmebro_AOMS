const express = require('express');
const { pool, truyVan } = require('../db');
const { xacThuc, choPhep } = require('../middleware/auth');
const { validateBody } = require('../middleware/validate');
const { readImage, uploadImage, sendImage } = require('../utils/images');
const { canTransitionIncident } = require('../utils/incident');
const {
    INCIDENT_STATUSES,
    validateCreateIncident,
    validateAssignment,
    validateIncidentStatus,
    validateRating,
    validateIncidentId,
} = require('../validators/incident');

const router = express.Router();

const incidentSelect = `
    SELECT sc.id, sc.nguoi_dung_id, nd.ho_ten AS nguoi_tao,
           sc.can_ho_id, c.ma_can_ho, c.toa_nha_id, t.ten AS ten_toa_nha,
           sc.tieu_de, sc.mo_ta, sc.danh_muc, sc.vi_tri, sc.anh_url, sc.trang_thai,
           sc.tao_luc, sc.cap_nhat_luc, sc.hoan_tat_luc,
           pc.nhan_vien_id, nv.ho_ten AS ten_nhan_vien
    FROM su_co sc
    JOIN nguoi_dung nd ON nd.id = sc.nguoi_dung_id
    JOIN can_ho c ON c.id = sc.can_ho_id
    JOIN toa_nha t ON t.id = c.toa_nha_id
    LEFT JOIN phan_cong_su_co pc ON pc.su_co_id = sc.id AND pc.ket_thuc_luc IS NULL
    LEFT JOIN nguoi_dung nv ON nv.id = pc.nhan_vien_id
`;

function mapIncident(row) {
    return {
        id: row.id,
        nguoiDungId: row.nguoi_dung_id,
        nguoiTao: row.nguoi_tao,
        canHoId: row.can_ho_id,
        maCanHo: row.ma_can_ho,
        toaNhaId: row.toa_nha_id,
        tenToaNha: row.ten_toa_nha,
        tieuDe: row.tieu_de,
        moTa: row.mo_ta,
        danhMuc: row.danh_muc,
        viTri: row.vi_tri,
        anhUrl: row.anh_url && `/api/su-co/${row.id}/anh`,
        trangThai: row.trang_thai,
        taoLuc: row.tao_luc,
        capNhatLuc: row.cap_nhat_luc,
        hoanTatLuc: row.hoan_tat_luc,
        nhanVienId: row.nhan_vien_id,
        tenNhanVien: row.ten_nhan_vien,
    };
}

function mapHistory(row) {
    return {
        id: row.id,
        nguoiDungId: row.nguoi_dung_id,
        nguoiDung: row.ho_ten,
        hanhDong: row.hanh_dong,
        trangThaiCu: row.trang_thai_cu,
        trangThaiMoi: row.trang_thai_moi,
        ghiChu: row.ghi_chu,
        taoLuc: row.tao_luc,
    };
}

async function loadIncident(id) {
    const result = await truyVan(`${incidentSelect} WHERE sc.id = $1`, [id]);
    return result.rows[0] || null;
}

async function canAccessIncident(user, incident) {
    if (user.vaiTro === 'QUAN_LY') {
        return true;
    }
    if (user.vaiTro === 'CU_DAN') {
        return incident.nguoi_dung_id === user.id;
    }
    if (user.vaiTro === 'KY_THUAT') {
        const assignment = await truyVan(
            `SELECT 1 FROM phan_cong_su_co
             WHERE su_co_id = $1 AND nhan_vien_id = $2 AND ket_thuc_luc IS NULL`,
            [incident.id, user.id],
        );
        return assignment.rows.length > 0;
    }
    return false;
}

router.use(xacThuc);

router.post('/', choPhep('CU_DAN'), validateBody(validateCreateIncident), async (req, res, next) => {
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        const apartment = await client.query(
            `SELECT c.id
             FROM can_ho c
             JOIN cu_dan cd ON cd.can_ho_id = c.id
             WHERE c.id = $1 AND cd.nguoi_dung_id = $2
               AND cd.bat_dau <= CURRENT_DATE
               AND (cd.ket_thuc IS NULL OR cd.ket_thuc >= CURRENT_DATE)
             FOR SHARE OF c, cd`,
            [req.body.canHoId, req.nguoiDung.id],
        );
        if (apartment.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền tạo sự cố cho căn hộ này' });
        }
        const incident = await client.query(
            `INSERT INTO su_co (nguoi_dung_id, can_ho_id, tieu_de, mo_ta, danh_muc, vi_tri)
             VALUES ($1, $2, $3, $4, $5, $6)
             RETURNING id, nguoi_dung_id, can_ho_id, tieu_de, mo_ta, danh_muc, vi_tri,
                       trang_thai, tao_luc, cap_nhat_luc, hoan_tat_luc`,
            [
                req.nguoiDung.id,
                req.body.canHoId,
                req.body.tieuDe.trim(),
                req.body.moTa.trim(),
                req.body.danhMuc ? req.body.danhMuc.trim() : null,
                req.body.viTri || 'CAN_HO',
            ],
        );
        await client.query(
            `INSERT INTO lich_su_su_co
             (su_co_id, nguoi_dung_id, hanh_dong, trang_thai_cu, trang_thai_moi)
             VALUES ($1, $2, 'TAO_MOI', NULL, 'MOI')`,
            [incident.rows[0].id, req.nguoiDung.id],
        );
        await client.query('COMMIT');
        res.status(201).json({
            thanhCong: true,
            duLieu: {
                id: incident.rows[0].id,
                nguoiDungId: incident.rows[0].nguoi_dung_id,
                canHoId: incident.rows[0].can_ho_id,
                tieuDe: incident.rows[0].tieu_de,
                moTa: incident.rows[0].mo_ta,
                danhMuc: incident.rows[0].danh_muc,
                viTri: incident.rows[0].vi_tri,
                anhUrl: null,
                trangThai: incident.rows[0].trang_thai,
                taoLuc: incident.rows[0].tao_luc,
                capNhatLuc: incident.rows[0].cap_nhat_luc,
                hoanTatLuc: incident.rows[0].hoan_tat_luc,
            },
        });
    } catch (error) {
        await client.query('ROLLBACK');
        next(error);
    } finally {
        client.release();
    }
});

router.get('/', async (req, res, next) => {
    try {
        const params = [];
        const conditions = [];
        if (req.nguoiDung.vaiTro === 'CU_DAN') {
            params.push(req.nguoiDung.id);
            conditions.push(`sc.nguoi_dung_id = $${params.length}`);
        } else if (req.nguoiDung.vaiTro === 'KY_THUAT') {
            params.push(req.nguoiDung.id);
            conditions.push(`EXISTS (
                SELECT 1 FROM phan_cong_su_co pc_scope
                WHERE pc_scope.su_co_id = sc.id
                  AND pc_scope.nhan_vien_id = $${params.length}
                  AND pc_scope.ket_thuc_luc IS NULL
            )`);
        } else if (req.nguoiDung.vaiTro !== 'QUAN_LY') {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền thực hiện' });
        }
        if (req.query.trangThai !== undefined) {
            if (!INCIDENT_STATUSES.includes(req.query.trangThai)) {
                return res.status(400).json({ thanhCong: false, loi: 'Trạng thái sự cố không hợp lệ' });
            }
            params.push(req.query.trangThai);
            conditions.push(`sc.trang_thai = $${params.length}`);
        }
        const where = conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';
        const result = await truyVan(
            `${incidentSelect} ${where} ORDER BY sc.tao_luc DESC, sc.id DESC`,
            params,
        );
        res.json({ thanhCong: true, duLieu: result.rows.map(mapIncident) });
    } catch (error) {
        next(error);
    }
});

router.put('/:id/anh', choPhep('CU_DAN'), validateIncidentId, readImage, async (req, res, next) => {
    try {
        const incident = await loadIncident(req.params.id);
        if (!incident || incident.nguoi_dung_id !== req.nguoiDung.id) {
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy sự cố' });
        }
        if (incident.trang_thai !== 'MOI') {
            return res.status(409).json({ thanhCong: false, loi: 'Chỉ thêm được ảnh khi sự cố chưa tiếp nhận' });
        }
        const path = `su-co/${incident.id}`;
        await uploadImage(path, req);
        await truyVan('UPDATE su_co SET anh_url = $1 WHERE id = $2', [path, incident.id]);
        res.json({ thanhCong: true, duLieu: mapIncident(await loadIncident(incident.id)) });
    } catch (error) {
        next(error);
    }
});

router.get('/:id/anh', validateIncidentId, async (req, res, next) => {
    try {
        const incident = await loadIncident(req.params.id);
        if (!incident || !incident.anh_url) {
            return res.status(404).json({ thanhCong: false, loi: 'Sự cố không có ảnh' });
        }
        if (!await canAccessIncident(req.nguoiDung, incident)) {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền thực hiện' });
        }
        await sendImage(incident.anh_url, res);
    } catch (error) {
        next(error);
    }
});

router.get('/:id', validateIncidentId, async (req, res, next) => {
    try {
        const incident = await loadIncident(req.params.id);
        if (!incident) {
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy sự cố' });
        }
        if (!await canAccessIncident(req.nguoiDung, incident)) {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền xem sự cố này' });
        }
        const [history, rating] = await Promise.all([
            truyVan(
                `SELECT ls.id, ls.nguoi_dung_id, nd.ho_ten, ls.hanh_dong,
                        ls.trang_thai_cu, ls.trang_thai_moi, ls.ghi_chu, ls.tao_luc
                 FROM lich_su_su_co ls
                 JOIN nguoi_dung nd ON nd.id = ls.nguoi_dung_id
                 WHERE ls.su_co_id = $1
                 ORDER BY ls.tao_luc, ls.id`,
                [req.params.id],
            ),
            truyVan(
                `SELECT id, nguoi_dung_id, diem, nhan_xet, tao_luc
                 FROM danh_gia_su_co WHERE su_co_id = $1`,
                [req.params.id],
            ),
        ]);
        const detail = {
            ...mapIncident(incident),
            lichSu: history.rows.map(mapHistory),
            danhGia: rating.rows.length === 0 ? null : {
                id: rating.rows[0].id,
                nguoiDungId: rating.rows[0].nguoi_dung_id,
                diem: rating.rows[0].diem,
                nhanXet: rating.rows[0].nhan_xet,
                taoLuc: rating.rows[0].tao_luc,
            },
        };
        res.json({ thanhCong: true, duLieu: detail });
    } catch (error) {
        next(error);
    }
});

router.patch('/:id/tiep-nhan', choPhep('QUAN_LY'), validateIncidentId, async (req, res, next) => {
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        const incident = await client.query(
            'SELECT id, trang_thai FROM su_co WHERE id = $1 FOR UPDATE',
            [req.params.id],
        );
        if (incident.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy sự cố' });
        }
        if (incident.rows[0].trang_thai !== 'MOI') {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Chỉ sự cố mới mới được tiếp nhận' });
        }
        await client.query(
            `UPDATE su_co SET trang_thai = 'DA_TIEP_NHAN', cap_nhat_luc = NOW()
             WHERE id = $1`,
            [req.params.id],
        );
        await client.query(
            `INSERT INTO lich_su_su_co
             (su_co_id, nguoi_dung_id, hanh_dong, trang_thai_cu, trang_thai_moi)
             VALUES ($1, $2, 'TIEP_NHAN', 'MOI', 'DA_TIEP_NHAN')`,
            [req.params.id, req.nguoiDung.id],
        );
        await client.query('COMMIT');
        const updated = await loadIncident(req.params.id);
        res.json({ thanhCong: true, duLieu: mapIncident(updated) });
    } catch (error) {
        await client.query('ROLLBACK');
        next(error);
    } finally {
        client.release();
    }
});

router.patch('/:id/phan-cong', choPhep('QUAN_LY'), validateIncidentId, validateBody(validateAssignment), async (req, res, next) => {
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        const incident = await client.query(
            'SELECT id, trang_thai FROM su_co WHERE id = $1 FOR UPDATE',
            [req.params.id],
        );
        if (incident.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy sự cố' });
        }
        if (!['DA_TIEP_NHAN', 'DANG_XU_LY'].includes(incident.rows[0].trang_thai)) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Chỉ sự cố đã tiếp nhận hoặc đang xử lý mới được phân công' });
        }
        const technician = await client.query(
            'SELECT id, ho_ten FROM nguoi_dung WHERE id = $1 AND vai_tro = $2 FOR SHARE',
            [req.body.nhanVienId, 'KY_THUAT'],
        );
        if (technician.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(400).json({ thanhCong: false, loi: 'Tài khoản không phải nhân viên kỹ thuật hợp lệ' });
        }
        const previous = await client.query(
            `UPDATE phan_cong_su_co
             SET ket_thuc_luc = NOW()
             WHERE su_co_id = $1 AND ket_thuc_luc IS NULL
             RETURNING nhan_vien_id`,
            [req.params.id],
        );
        await client.query(
            `INSERT INTO phan_cong_su_co (su_co_id, nhan_vien_id, phan_cong_boi)
             VALUES ($1, $2, $3)`,
            [req.params.id, req.body.nhanVienId, req.nguoiDung.id],
        );
        const note = previous.rows.length > 0
            ? `Phân công lại cho ${technician.rows[0].ho_ten}`
            : `Phân công cho ${technician.rows[0].ho_ten}`;
        await client.query(
            `INSERT INTO lich_su_su_co
             (su_co_id, nguoi_dung_id, hanh_dong, trang_thai_cu, trang_thai_moi, ghi_chu)
             VALUES ($1, $2, 'PHAN_CONG', $3, $3, $4)`,
            [req.params.id, req.nguoiDung.id, incident.rows[0].trang_thai, note],
        );
        await client.query(
            'UPDATE su_co SET cap_nhat_luc = NOW() WHERE id = $1',
            [req.params.id],
        );
        await client.query('COMMIT');
        res.json({
            thanhCong: true,
            duLieu: {
                suCoId: Number(req.params.id),
                nhanVienId: technician.rows[0].id,
                tenNhanVien: technician.rows[0].ho_ten,
            },
        });
    } catch (error) {
        await client.query('ROLLBACK');
        next(error);
    } finally {
        client.release();
    }
});

router.patch('/:id/trang-thai', choPhep('KY_THUAT'), validateIncidentId, validateBody(validateIncidentStatus), async (req, res, next) => {
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        const incident = await client.query(
            'SELECT id, trang_thai FROM su_co WHERE id = $1 FOR UPDATE',
            [req.params.id],
        );
        if (incident.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy sự cố' });
        }
        const assignment = await client.query(
            `SELECT 1 FROM phan_cong_su_co
             WHERE su_co_id = $1 AND nhan_vien_id = $2 AND ket_thuc_luc IS NULL`,
            [req.params.id, req.nguoiDung.id],
        );
        if (assignment.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(403).json({ thanhCong: false, loi: 'Sự cố chưa được phân công cho bạn' });
        }
        const currentStatus = incident.rows[0].trang_thai;
        if (!canTransitionIncident(currentStatus, req.body.trangThai)) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Chuyển trạng thái sự cố không hợp lệ' });
        }
        await client.query(
            `UPDATE su_co
             SET trang_thai = $1, cap_nhat_luc = NOW(),
                 hoan_tat_luc = CASE WHEN $1::varchar = 'DA_HOAN_TAT' THEN NOW() ELSE hoan_tat_luc END
             WHERE id = $2`,
            [req.body.trangThai, req.params.id],
        );
        await client.query(
            `INSERT INTO lich_su_su_co
             (su_co_id, nguoi_dung_id, hanh_dong, trang_thai_cu, trang_thai_moi, ghi_chu)
             VALUES ($1, $2, 'CAP_NHAT_TRANG_THAI', $3, $4, $5)`,
            [req.params.id, req.nguoiDung.id, currentStatus, req.body.trangThai, req.body.ghiChu || null],
        );
        await client.query('COMMIT');
        const updated = await loadIncident(req.params.id);
        res.json({ thanhCong: true, duLieu: mapIncident(updated) });
    } catch (error) {
        await client.query('ROLLBACK');
        next(error);
    } finally {
        client.release();
    }
});

router.post('/:id/danh-gia', choPhep('CU_DAN'), validateIncidentId, validateBody(validateRating), async (req, res, next) => {
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        const incident = await client.query(
            'SELECT id, nguoi_dung_id, trang_thai FROM su_co WHERE id = $1 FOR UPDATE',
            [req.params.id],
        );
        if (incident.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy sự cố' });
        }
        if (incident.rows[0].nguoi_dung_id !== req.nguoiDung.id) {
            await client.query('ROLLBACK');
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền đánh giá sự cố này' });
        }
        if (incident.rows[0].trang_thai !== 'DA_HOAN_TAT') {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Chỉ được đánh giá sự cố đã hoàn tất' });
        }
        const rating = await client.query(
            `INSERT INTO danh_gia_su_co (su_co_id, nguoi_dung_id, diem, nhan_xet)
             VALUES ($1, $2, $3, $4)
             RETURNING id, nguoi_dung_id, diem, nhan_xet, tao_luc`,
            [req.params.id, req.nguoiDung.id, req.body.diem, req.body.nhanXet || null],
        );
        await client.query(
            `UPDATE su_co SET trang_thai = 'DA_DONG', cap_nhat_luc = NOW()
             WHERE id = $1`,
            [req.params.id],
        );
        await client.query(
            `INSERT INTO lich_su_su_co
             (su_co_id, nguoi_dung_id, hanh_dong, trang_thai_cu, trang_thai_moi, ghi_chu)
             VALUES ($1, $2, 'DANH_GIA', 'DA_HOAN_TAT', 'DA_DONG', $3)`,
            [req.params.id, req.nguoiDung.id, req.body.nhanXet || null],
        );
        await client.query('COMMIT');
        res.status(201).json({
            thanhCong: true,
            duLieu: {
                id: rating.rows[0].id,
                nguoiDungId: rating.rows[0].nguoi_dung_id,
                diem: rating.rows[0].diem,
                nhanXet: rating.rows[0].nhan_xet,
                taoLuc: rating.rows[0].tao_luc,
            },
        });
    } catch (error) {
        await client.query('ROLLBACK');
        if (error.code === '23505') {
            return res.status(409).json({ thanhCong: false, loi: 'Sự cố đã được đánh giá' });
        }
        next(error);
    } finally {
        client.release();
    }
});

module.exports = router;
