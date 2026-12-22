const express = require('express');
const { pool, truyVan } = require('../db');
const { xacThuc, choPhep } = require('../middleware/auth');
const { validateBody } = require('../middleware/validate');
const { hasCapacity } = require('../utils/facility');
const { calculateLineAmount } = require('../utils/billing');
const {
    validateCatalogService,
    validateCatalogServiceUpdate,
    validateServiceSlot,
    validateServiceBooking,
    validateId,
} = require('../validators/services');

const router = express.Router();
const serviceFields = `
    ds.id, ds.toa_nha_id, t.ten AS ten_toa_nha, ds.ma_dich_vu, ds.ten,
    ds.nhom, ds.mo_ta, ds.don_gia, ds.thoi_luong_phut, ds.dang_hoat_dong
`;

function mapService(row) {
    return {
        id: row.id,
        toaNhaId: row.toa_nha_id,
        tenToaNha: row.ten_toa_nha,
        maDichVu: row.ma_dich_vu,
        ten: row.ten,
        nhom: row.nhom,
        moTa: row.mo_ta,
        donGia: row.don_gia,
        thoiLuongPhut: row.thoi_luong_phut,
        dangHoatDong: row.dang_hoat_dong,
    };
}

router.use(xacThuc);

router.get('/dich-vu', async (req, res, next) => {
    try {
        let where = '';
        const params = [];
        if (req.nguoiDung.vaiTro === 'CU_DAN') {
            params.push(req.nguoiDung.id);
            where = `WHERE ds.dang_hoat_dong = TRUE AND EXISTS (
                SELECT 1 FROM cu_dan cd
                JOIN can_ho c ON c.id = cd.can_ho_id
                WHERE cd.nguoi_dung_id = $1 AND c.toa_nha_id = ds.toa_nha_id
                  AND cd.bat_dau <= CURRENT_DATE
                  AND (cd.ket_thuc IS NULL OR cd.ket_thuc >= CURRENT_DATE)
            )`;
        } else if (req.nguoiDung.vaiTro !== 'QUAN_LY') {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền thực hiện' });
        }
        const result = await truyVan(
            `SELECT ${serviceFields}
             FROM dich_vu ds JOIN toa_nha t ON t.id = ds.toa_nha_id
             ${where}
             ORDER BY ds.toa_nha_id, ds.ten, ds.id`,
            params,
        );
        res.json({ thanhCong: true, duLieu: result.rows.map(mapService) });
    } catch (error) {
        next(error);
    }
});

router.post('/dich-vu', choPhep('QUAN_LY'), validateBody(validateCatalogService), async (req, res, next) => {
    try {
        const result = await truyVan(
            `INSERT INTO dich_vu
             (toa_nha_id, ma_dich_vu, ten, nhom, mo_ta, don_gia, thoi_luong_phut)
             VALUES ($1, $2, $3, $4, $5, $6, $7)
             RETURNING id`,
            [
                req.body.toaNhaId,
                req.body.maDichVu.trim().toUpperCase(),
                req.body.ten.trim(),
                req.body.nhom ? req.body.nhom.trim() : null,
                req.body.moTa || null,
                req.body.donGia === undefined ? 0 : req.body.donGia,
                req.body.thoiLuongPhut || 60,
            ],
        );
        const service = await truyVan(
            `SELECT ${serviceFields}
             FROM dich_vu ds JOIN toa_nha t ON t.id = ds.toa_nha_id
             WHERE ds.id = $1`,
            [result.rows[0].id],
        );
        res.status(201).json({ thanhCong: true, duLieu: mapService(service.rows[0]) });
    } catch (error) {
        if (error.code === '23505') {
            return res.status(409).json({ thanhCong: false, loi: 'Mã dịch vụ đã tồn tại trong tòa nhà' });
        }
        if (error.code === '23503') {
            return res.status(400).json({ thanhCong: false, loi: 'Tòa nhà không tồn tại' });
        }
        next(error);
    }
});

router.patch('/dich-vu/:id', choPhep('QUAN_LY'), validateId, validateBody(validateCatalogServiceUpdate), async (req, res, next) => {
    const columns = {
        maDichVu: 'ma_dich_vu',
        ten: 'ten',
        nhom: 'nhom',
        moTa: 'mo_ta',
        donGia: 'don_gia',
        thoiLuongPhut: 'thoi_luong_phut',
        dangHoatDong: 'dang_hoat_dong',
    };
    const fields = [];
    const values = [];
    for (const [field, column] of Object.entries(columns)) {
        if (req.body[field] !== undefined) {
            const value = typeof req.body[field] === 'string' ? req.body[field].trim() : req.body[field];
            values.push(field === 'maDichVu' ? value.toUpperCase() : value);
            fields.push(`${column} = $${values.length}`);
        }
    }
    values.push(req.params.id);
    try {
        const result = await truyVan(
            `UPDATE dich_vu SET ${fields.join(', ')} WHERE id = $${values.length} RETURNING id`,
            values,
        );
        if (result.rows.length === 0) {
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy dịch vụ' });
        }
        const service = await truyVan(
            `SELECT ${serviceFields}
             FROM dich_vu ds JOIN toa_nha t ON t.id = ds.toa_nha_id
             WHERE ds.id = $1`,
            [req.params.id],
        );
        res.json({ thanhCong: true, duLieu: mapService(service.rows[0]) });
    } catch (error) {
        if (error.code === '23505') {
            return res.status(409).json({ thanhCong: false, loi: 'Mã dịch vụ đã tồn tại trong tòa nhà' });
        }
        next(error);
    }
});

router.get('/dich-vu/:id/khung-gio', validateId, async (req, res, next) => {
    try {
        let residentScope = '';
        const values = [req.params.id];
        if (req.nguoiDung.vaiTro === 'CU_DAN') {
            values.push(req.nguoiDung.id);
            residentScope = `AND EXISTS (
                SELECT 1 FROM cu_dan cd
                JOIN can_ho c ON c.id = cd.can_ho_id
                WHERE cd.nguoi_dung_id = $2 AND c.toa_nha_id = ds.toa_nha_id
                  AND cd.bat_dau <= CURRENT_DATE
                  AND (cd.ket_thuc IS NULL OR cd.ket_thuc >= CURRENT_DATE)
            )`;
        } else if (req.nguoiDung.vaiTro !== 'QUAN_LY') {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền thực hiện' });
        }
        const service = await truyVan(
            `SELECT ds.id FROM dich_vu ds
             WHERE ds.id = $1
             ${req.nguoiDung.vaiTro === 'CU_DAN' ? 'AND ds.dang_hoat_dong = TRUE' : ''}
             ${residentScope}`,
            values,
        );
        if (service.rows.length === 0) {
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy dịch vụ đang hoạt động' });
        }
        const slots = await truyVan(
            `SELECT kg.id, kg.dich_vu_id, kg.bat_dau, kg.ket_thuc, kg.suc_chua,
                    kg.gioi_han_moi_nguoi,
                    COALESCE(SUM(ddv.so_luong) FILTER (WHERE ddv.trang_thai = 'DA_DAT'), 0)::int AS da_dat
             FROM khung_gio_dich_vu kg
             LEFT JOIN dat_dich_vu ddv ON ddv.khung_gio_id = kg.id
             WHERE kg.dich_vu_id = $1 AND kg.bat_dau > NOW()
             GROUP BY kg.id ORDER BY kg.bat_dau`,
            [req.params.id],
        );
        res.json({
            thanhCong: true,
            duLieu: slots.rows.map((row) => ({
                id: row.id,
                dichVuId: row.dich_vu_id,
                batDau: row.bat_dau,
                ketThuc: row.ket_thuc,
                sucChua: row.suc_chua,
                gioiHanMoiNguoi: row.gioi_han_moi_nguoi,
                daDat: row.da_dat,
                conTrong: row.suc_chua - row.da_dat,
            })),
        });
    } catch (error) {
        next(error);
    }
});

router.post('/dich-vu/:id/khung-gio', choPhep('QUAN_LY'), validateId, validateBody(validateServiceSlot), async (req, res, next) => {
    const client = await pool.connect();
    try {
        if (Date.parse(req.body.batDau) <= Date.now()) {
            return res.status(400).json({ thanhCong: false, loi: 'Khung giờ phải bắt đầu trong tương lai' });
        }
        await client.query('BEGIN');
        const service = await client.query(
            'SELECT id FROM dich_vu WHERE id = $1 AND dang_hoat_dong = TRUE FOR UPDATE',
            [req.params.id],
        );
        if (service.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy dịch vụ đang hoạt động' });
        }
        const overlap = await client.query(
            `SELECT 1 FROM khung_gio_dich_vu
             WHERE dich_vu_id = $1 AND bat_dau < $3::timestamptz AND ket_thuc > $2::timestamptz
             LIMIT 1`,
            [req.params.id, req.body.batDau, req.body.ketThuc],
        );
        if (overlap.rows.length > 0) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Khung giờ dịch vụ bị trùng' });
        }
        const slot = await client.query(
            `INSERT INTO khung_gio_dich_vu
             (dich_vu_id, bat_dau, ket_thuc, suc_chua, gioi_han_moi_nguoi)
             VALUES ($1, $2, $3, $4, $5)
             RETURNING id, dich_vu_id, bat_dau, ket_thuc, suc_chua, gioi_han_moi_nguoi`,
            [
                req.params.id,
                req.body.batDau,
                req.body.ketThuc,
                req.body.sucChua,
                req.body.gioiHanMoiNguoi || null,
            ],
        );
        await client.query('COMMIT');
        const row = slot.rows[0];
        res.status(201).json({
            thanhCong: true,
            duLieu: {
                id: row.id,
                dichVuId: row.dich_vu_id,
                batDau: row.bat_dau,
                ketThuc: row.ket_thuc,
                sucChua: row.suc_chua,
                gioiHanMoiNguoi: row.gioi_han_moi_nguoi,
            },
        });
    } catch (error) {
        await client.query('ROLLBACK');
        next(error);
    } finally {
        client.release();
    }
});

router.post('/dich-vu/:id/dat-cho', choPhep('CU_DAN'), validateId, validateBody(validateServiceBooking), async (req, res, next) => {
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        const slotResult = await client.query(
            `SELECT kg.id, kg.suc_chua, kg.gioi_han_moi_nguoi, kg.bat_dau,
                    ds.toa_nha_id, ds.don_gia
             FROM khung_gio_dich_vu kg
             JOIN dich_vu ds ON ds.id = kg.dich_vu_id
             WHERE kg.id = $1 AND ds.id = $2 AND ds.dang_hoat_dong = TRUE
             FOR UPDATE OF kg, ds`,
            [req.body.khungGioId, req.params.id],
        );
        if (slotResult.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy khung giờ dịch vụ' });
        }
        const slot = slotResult.rows[0];
        if (new Date(slot.bat_dau).getTime() <= Date.now()) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Khung giờ đã bắt đầu hoặc đã qua' });
        }
        const apartment = await client.query(
            `SELECT cd.can_ho_id FROM cu_dan cd
             JOIN can_ho c ON c.id = cd.can_ho_id
             WHERE cd.nguoi_dung_id = $1 AND c.toa_nha_id = $2
               AND cd.bat_dau <= CURRENT_DATE
               AND (cd.ket_thuc IS NULL OR cd.ket_thuc >= CURRENT_DATE)
               AND ($3::int IS NULL OR cd.can_ho_id = $3)
             ORDER BY cd.bat_dau DESC, cd.id DESC
             LIMIT 1`,
            [req.nguoiDung.id, slot.toa_nha_id, req.body.canHoId || null],
        );
        if (apartment.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền đặt dịch vụ của tòa nhà này' });
        }
        const quantity = req.body.soLuong || 1;
        const totals = await client.query(
            `SELECT
                 COALESCE(SUM(so_luong), 0)::int AS da_dat,
                 COALESCE(SUM(so_luong) FILTER (
                     WHERE nguoi_dung_id = $2 AND trang_thai = 'DA_DAT'
                 ), 0)::int AS nguoi_dung_da_dat,
                 COUNT(*) FILTER (
                     WHERE nguoi_dung_id = $2 AND trang_thai = 'DA_DAT'
                 )::int AS so_luot_cua_nguoi_dung
             FROM dat_dich_vu
             WHERE khung_gio_id = $1 AND trang_thai = 'DA_DAT'`,
            [req.body.khungGioId, req.nguoiDung.id],
        );
        if (totals.rows[0].so_luot_cua_nguoi_dung > 0) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Bạn đã đặt khung giờ dịch vụ này' });
        }
        if (slot.gioi_han_moi_nguoi !== null
            && totals.rows[0].nguoi_dung_da_dat + quantity > slot.gioi_han_moi_nguoi) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Số lượng đặt vượt giới hạn của cư dân trong khung giờ' });
        }
        if (!hasCapacity(totals.rows[0].da_dat, quantity, slot.suc_chua)) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Khung giờ dịch vụ đã hết sức chứa' });
        }
        const booking = await client.query(
            `INSERT INTO dat_dich_vu
             (khung_gio_id, nguoi_dung_id, can_ho_id, so_luong, don_gia)
             VALUES ($1, $2, $3, $4, $5)
             RETURNING id, khung_gio_id, nguoi_dung_id, can_ho_id, so_luong, don_gia, trang_thai, tao_luc`,
            [req.body.khungGioId, req.nguoiDung.id, apartment.rows[0].can_ho_id, quantity, slot.don_gia],
        );
        await client.query('COMMIT');
        const row = booking.rows[0];
        res.status(201).json({
            thanhCong: true,
            duLieu: {
                id: row.id,
                khungGioId: row.khung_gio_id,
                nguoiDungId: row.nguoi_dung_id,
                canHoId: row.can_ho_id,
                soLuong: row.so_luong,
                donGia: row.don_gia,
                thanhTien: calculateLineAmount(row.so_luong, row.don_gia),
                trangThai: row.trang_thai,
                taoLuc: row.tao_luc,
            },
        });
    } catch (error) {
        await client.query('ROLLBACK');
        if (error.code === '23505') {
            return res.status(409).json({ thanhCong: false, loi: 'Bạn đã đặt khung giờ dịch vụ này' });
        }
        next(error);
    } finally {
        client.release();
    }
});

router.get('/dat-dich-vu', async (req, res, next) => {
    try {
        const params = [];
        const conditions = [];
        if (req.nguoiDung.vaiTro === 'CU_DAN') {
            params.push(req.nguoiDung.id);
            conditions.push(`ddv.nguoi_dung_id = $${params.length}`);
        } else if (req.nguoiDung.vaiTro !== 'QUAN_LY') {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền thực hiện' });
        }
        if (req.query.trangThai !== undefined) {
            if (!['DA_DAT', 'DA_HUY'].includes(req.query.trangThai)) {
                return res.status(400).json({ thanhCong: false, loi: 'Trạng thái đặt dịch vụ không hợp lệ' });
            }
            params.push(req.query.trangThai);
            conditions.push(`ddv.trang_thai = $${params.length}`);
        }
        if (req.query.canHoId !== undefined && req.nguoiDung.vaiTro === 'QUAN_LY') {
            if (!/^[1-9]\d*$/.test(req.query.canHoId)) {
                return res.status(400).json({ thanhCong: false, loi: 'ID căn hộ không hợp lệ' });
            }
            params.push(Number(req.query.canHoId));
            conditions.push(`ddv.can_ho_id = $${params.length}`);
        }
        const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
        const result = await truyVan(
            `SELECT ddv.id, ddv.nguoi_dung_id, nd.ho_ten, ddv.can_ho_id, c.ma_can_ho,
                    ddv.khung_gio_id, ds.id AS dich_vu_id, ds.ma_dich_vu, ds.ten AS ten_dich_vu,
                    kg.bat_dau, kg.ket_thuc, ddv.so_luong, ddv.don_gia, ddv.trang_thai,
                    ddv.tao_luc, ddv.huy_luc
             FROM dat_dich_vu ddv
             JOIN nguoi_dung nd ON nd.id = ddv.nguoi_dung_id
             JOIN can_ho c ON c.id = ddv.can_ho_id
             JOIN khung_gio_dich_vu kg ON kg.id = ddv.khung_gio_id
             JOIN dich_vu ds ON ds.id = kg.dich_vu_id
             ${where}
             ORDER BY kg.bat_dau DESC, ddv.id DESC`,
            params,
        );
        res.json({
            thanhCong: true,
            duLieu: result.rows.map((row) => ({
                id: row.id,
                nguoiDungId: row.nguoi_dung_id,
                hoTen: req.nguoiDung.vaiTro === 'QUAN_LY' ? row.ho_ten : undefined,
                canHoId: row.can_ho_id,
                maCanHo: row.ma_can_ho,
                khungGioId: row.khung_gio_id,
                dichVuId: row.dich_vu_id,
                maDichVu: row.ma_dich_vu,
                tenDichVu: row.ten_dich_vu,
                batDau: row.bat_dau,
                ketThuc: row.ket_thuc,
                soLuong: row.so_luong,
                donGia: row.don_gia,
                thanhTien: calculateLineAmount(row.so_luong, row.don_gia),
                trangThai: row.trang_thai,
                taoLuc: row.tao_luc,
                huyLuc: row.huy_luc,
            })),
        });
    } catch (error) {
        next(error);
    }
});

router.delete('/dat-dich-vu/:id', validateId, async (req, res, next) => {
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        const booking = await client.query(
            `SELECT ddv.id, ddv.nguoi_dung_id, ddv.trang_thai, kg.bat_dau
             FROM dat_dich_vu ddv
             JOIN khung_gio_dich_vu kg ON kg.id = ddv.khung_gio_id
             WHERE ddv.id = $1 FOR UPDATE OF ddv, kg`,
            [req.params.id],
        );
        if (booking.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy lượt đặt dịch vụ' });
        }
        const row = booking.rows[0];
        if (req.nguoiDung.vaiTro !== 'QUAN_LY'
            && (req.nguoiDung.vaiTro !== 'CU_DAN' || row.nguoi_dung_id !== req.nguoiDung.id)) {
            await client.query('ROLLBACK');
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền hủy lượt đặt này' });
        }
        if (row.trang_thai !== 'DA_DAT' || new Date(row.bat_dau).getTime() <= Date.now()) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Không thể hủy lượt đặt đã hủy hoặc khung giờ đã bắt đầu' });
        }
        await client.query(
            `UPDATE dat_dich_vu SET trang_thai = 'DA_HUY', huy_luc = NOW() WHERE id = $1`,
            [req.params.id],
        );
        await client.query('COMMIT');
        res.status(204).send();
    } catch (error) {
        await client.query('ROLLBACK');
        next(error);
    } finally {
        client.release();
    }
});

module.exports = router;
