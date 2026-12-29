const express = require('express');
const { pool, truyVan } = require('../db');
const { xacThuc, choPhep } = require('../middleware/auth');
const { validateBody } = require('../middleware/validate');
const { hasCapacity } = require('../utils/facility');
const {
    validateFacility,
    validateFacilityUpdate,
    validateVisitorStatus,
    validateFacilitySlot,
    validateFacilityBooking,
    validateElevatorRegistration,
    validateVisitor,
    validateServiceRegistration,
    validateId,
} = require('../validators/services');

const router = express.Router();

async function residentHasApartment(userId, apartmentId, client = { query: truyVan }) {
    const result = await client.query(
        `SELECT c.id, c.toa_nha_id
         FROM can_ho c
         JOIN cu_dan cd ON cd.can_ho_id = c.id
         WHERE c.id = $1 AND cd.nguoi_dung_id = $2
           AND cd.bat_dau <= CURRENT_DATE
           AND (cd.ket_thuc IS NULL OR cd.ket_thuc >= CURRENT_DATE)
         LIMIT 1`,
        [apartmentId, userId],
    );
    return result.rows[0] || null;
}

function mapFacility(row) {
    return {
        id: row.id,
        toaNhaId: row.toa_nha_id,
        ten: row.ten,
        moTa: row.mo_ta,
        sucChua: row.suc_chua,
        dangHoatDong: row.dang_hoat_dong,
        khungGio: [],
    };
}

function mapElevator(row) {
    return {
        id: row.id,
        nguoiDungId: row.nguoi_dung_id,
        canHoId: row.can_ho_id,
        maCanHo: row.ma_can_ho,
        ngayChuyen: row.ngay_chuyen,
        gioBatDau: row.gio_bat_dau,
        gioKetThuc: row.gio_ket_thuc,
        ghiChu: row.ghi_chu,
        trangThai: row.trang_thai,
        taoLuc: row.tao_luc,
        duyetBoi: row.duyet_boi,
        duyetLuc: row.duyet_luc,
    };
}

function mapVisitor(row) {
    return {
        id: row.id,
        nguoiDungId: row.nguoi_dung_id,
        canHoId: row.can_ho_id,
        maCanHo: row.ma_can_ho,
        tenKhach: row.ten_khach,
        giayTo: row.giay_to,
        batDau: row.bat_dau,
        ketThuc: row.ket_thuc,
        ghiChu: row.ghi_chu,
        trangThai: row.trang_thai,
        taoLuc: row.tao_luc,
    };
}

function mapServiceRegistration(row) {
    return {
        id: row.id,
        nguoiDungId: row.nguoi_dung_id,
        canHoId: row.can_ho_id,
        maCanHo: row.ma_can_ho,
        tenDichVu: row.ten_dich_vu,
        moTa: row.mo_ta,
        trangThai: row.trang_thai,
        taoLuc: row.tao_luc,
        duyetBoi: row.duyet_boi,
        duyetLuc: row.duyet_luc,
    };
}

router.use(xacThuc);

router.get('/tien-ich', async (req, res, next) => {
    try {
        const params = [];
        let scope = '';
        if (req.nguoiDung.vaiTro === 'CU_DAN') {
            params.push(req.nguoiDung.id);
            scope = `AND EXISTS (
                SELECT 1 FROM cu_dan cd
                JOIN can_ho resident_apartment ON resident_apartment.id = cd.can_ho_id
                WHERE cd.nguoi_dung_id = $1
                  AND cd.bat_dau <= CURRENT_DATE
                  AND (cd.ket_thuc IS NULL OR cd.ket_thuc >= CURRENT_DATE)
                  AND resident_apartment.toa_nha_id = ti.toa_nha_id
            )`;
        } else if (req.nguoiDung.vaiTro !== 'QUAN_LY') {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền thực hiện' });
        }
        const facilities = await truyVan(
            `SELECT ti.id, ti.toa_nha_id, ti.ten, ti.mo_ta, ti.suc_chua, ti.dang_hoat_dong
             FROM tien_ich ti
             WHERE (ti.dang_hoat_dong = TRUE OR $${params.length + 1}::text = 'QUAN_LY')
             ${scope}
             ORDER BY ti.toa_nha_id, ti.ten`,
            [...params, req.nguoiDung.vaiTro],
        );
        const result = facilities.rows.map(mapFacility);
        if (result.length > 0) {
            const ids = result.map((facility) => facility.id);
            const slots = await truyVan(
                `SELECT kg.id, kg.tien_ich_id, kg.bat_dau, kg.ket_thuc, kg.suc_chua,
                        kg.gioi_han_moi_nguoi,
                        COALESCE(SUM(dti.so_luong) FILTER (WHERE dti.trang_thai = 'DA_DAT'), 0)::int AS da_dat
                 FROM khung_gio_tien_ich kg
                 LEFT JOIN dat_tien_ich dti ON dti.khung_gio_id = kg.id
                 WHERE kg.tien_ich_id = ANY($1::int[]) AND kg.bat_dau > NOW()
                 GROUP BY kg.id
                 ORDER BY kg.bat_dau`,
                [ids],
            );
            const byFacility = new Map(result.map((facility) => [facility.id, facility]));
            for (const slot of slots.rows) {
                byFacility.get(slot.tien_ich_id).khungGio.push({
                    id: slot.id,
                    batDau: slot.bat_dau,
                    ketThuc: slot.ket_thuc,
                    sucChua: slot.suc_chua,
                    gioiHanMoiNguoi: slot.gioi_han_moi_nguoi,
                    daDat: slot.da_dat,
                    conTrong: slot.suc_chua - slot.da_dat,
                });
            }
        }
        res.json({ thanhCong: true, duLieu: result });
    } catch (error) {
        next(error);
    }
});

router.post('/tien-ich', choPhep('QUAN_LY'), validateBody(validateFacility), async (req, res, next) => {
    try {
        const result = await truyVan(
            `INSERT INTO tien_ich (toa_nha_id, ten, mo_ta, suc_chua)
             VALUES ($1, $2, $3, $4)
             RETURNING id, toa_nha_id, ten, mo_ta, suc_chua, dang_hoat_dong`,
            [req.body.toaNhaId, req.body.ten.trim(), req.body.moTa || null, req.body.sucChua],
        );
        res.status(201).json({ thanhCong: true, duLieu: mapFacility(result.rows[0]) });
    } catch (error) {
        if (error.code === '23503') {
            return res.status(400).json({ thanhCong: false, loi: 'Tòa nhà không tồn tại' });
        }
        next(error);
    }
});

router.patch('/tien-ich/:id', choPhep('QUAN_LY'), validateId, validateBody(validateFacilityUpdate), async (req, res, next) => {
    const columns = { ten: 'ten', moTa: 'mo_ta', sucChua: 'suc_chua', dangHoatDong: 'dang_hoat_dong' };
    const fields = [];
    const values = [];
    for (const [field, column] of Object.entries(columns)) {
        if (req.body[field] !== undefined) {
            values.push(typeof req.body[field] === 'string' ? req.body[field].trim() : req.body[field]);
            fields.push(`${column} = $${values.length}`);
        }
    }
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        const result = await client.query(
            `UPDATE tien_ich SET ${fields.join(', ')} WHERE id = $${values.length + 1}
             RETURNING id, toa_nha_id, ten, mo_ta, suc_chua, dang_hoat_dong`,
            [...values, req.params.id],
        );
        if (result.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy tiện ích' });
        }
        const larger = await client.query(
            `SELECT MAX(suc_chua) AS suc_chua FROM khung_gio_tien_ich
             WHERE tien_ich_id = $1 AND ket_thuc > NOW()`,
            [req.params.id],
        );
        if (larger.rows[0].suc_chua > result.rows[0].suc_chua) {
            await client.query('ROLLBACK');
            return res.status(409).json({
                thanhCong: false,
                loi: `Có khung giờ sắp tới nhận ${larger.rows[0].suc_chua} người, sức chứa không được nhỏ hơn`,
            });
        }
        await client.query('COMMIT');
        res.json({ thanhCong: true, duLieu: mapFacility(result.rows[0]) });
    } catch (error) {
        await client.query('ROLLBACK');
        next(error);
    } finally {
        client.release();
    }
});

router.post('/tien-ich/:id/khung-gio', choPhep('QUAN_LY'), validateId, validateBody(validateFacilitySlot), async (req, res, next) => {
    const client = await pool.connect();
    try {
        if (Date.parse(req.body.batDau) <= Date.now()) {
            return res.status(400).json({ thanhCong: false, loi: 'Khung giờ phải bắt đầu trong tương lai' });
        }
        await client.query('BEGIN');
        const facility = await client.query(
            'SELECT id, suc_chua FROM tien_ich WHERE id = $1 AND dang_hoat_dong = TRUE FOR UPDATE',
            [req.params.id],
        );
        if (facility.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy tiện ích đang hoạt động' });
        }
        if (req.body.sucChua > facility.rows[0].suc_chua) {
            await client.query('ROLLBACK');
            return res.status(400).json({ thanhCong: false, loi: 'Sức chứa khung giờ vượt sức chứa tiện ích' });
        }
        const overlap = await client.query(
            `SELECT 1 FROM khung_gio_tien_ich
             WHERE tien_ich_id = $1 AND bat_dau < $3::timestamptz AND ket_thuc > $2::timestamptz
             LIMIT 1`,
            [req.params.id, req.body.batDau, req.body.ketThuc],
        );
        if (overlap.rows.length > 0) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Khung giờ này bị trùng với lịch đã tạo' });
        }
        const result = await client.query(
            `INSERT INTO khung_gio_tien_ich
             (tien_ich_id, bat_dau, ket_thuc, suc_chua, gioi_han_moi_nguoi)
             VALUES ($1, $2, $3, $4, $5)
             RETURNING id, tien_ich_id, bat_dau, ket_thuc, suc_chua, gioi_han_moi_nguoi`,
            [
                req.params.id,
                req.body.batDau,
                req.body.ketThuc,
                req.body.sucChua,
                req.body.gioiHanMoiNguoi || null,
            ],
        );
        await client.query('COMMIT');
        const row = result.rows[0];
        res.status(201).json({
            thanhCong: true,
            duLieu: {
                id: row.id,
                tienIchId: row.tien_ich_id,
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

router.post('/tien-ich/:id/dat-cho', choPhep('CU_DAN'), validateId, validateBody(validateFacilityBooking), async (req, res, next) => {
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        const slot = await client.query(
            `SELECT kg.id, kg.suc_chua, kg.gioi_han_moi_nguoi, kg.bat_dau, ti.toa_nha_id
             FROM khung_gio_tien_ich kg
             JOIN tien_ich ti ON ti.id = kg.tien_ich_id
             WHERE kg.id = $1 AND ti.id = $2 AND ti.dang_hoat_dong = TRUE
             FOR UPDATE OF kg`,
            [req.body.khungGioId, req.params.id],
        );
        if (slot.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy khung giờ' });
        }
        if (new Date(slot.rows[0].bat_dau).getTime() <= Date.now()) {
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
            [req.nguoiDung.id, slot.rows[0].toa_nha_id, req.body.canHoId || null],
        );
        if (apartment.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền đặt tiện ích của tòa nhà này' });
        }
        const count = await client.query(
            `SELECT COALESCE(SUM(so_luong), 0)::int AS da_dat,
                    COALESCE(SUM(so_luong) FILTER (
                        WHERE nguoi_dung_id = $2 AND trang_thai = 'DA_DAT'
                    ), 0)::int AS nguoi_dung_da_dat
             FROM dat_tien_ich
             WHERE khung_gio_id = $1 AND trang_thai = 'DA_DAT'`,
            [req.body.khungGioId, req.nguoiDung.id],
        );
        const quantity = req.body.soLuong || 1;
        if (slot.rows[0].gioi_han_moi_nguoi !== null
            && count.rows[0].nguoi_dung_da_dat + quantity > slot.rows[0].gioi_han_moi_nguoi) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Số lượng đặt vượt giới hạn của cư dân trong khung giờ' });
        }
        if (!hasCapacity(count.rows[0].da_dat, quantity, slot.rows[0].suc_chua)) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Khung giờ đã hết sức chứa' });
        }
        const booking = await client.query(
            `INSERT INTO dat_tien_ich (khung_gio_id, nguoi_dung_id, can_ho_id, so_luong)
             VALUES ($1, $2, $3, $4)
             RETURNING id, khung_gio_id, nguoi_dung_id, can_ho_id, so_luong, trang_thai, tao_luc`,
            [req.body.khungGioId, req.nguoiDung.id, apartment.rows[0].can_ho_id, quantity],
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
                trangThai: row.trang_thai,
                taoLuc: row.tao_luc,
            },
        });
    } catch (error) {
        await client.query('ROLLBACK');
        next(error);
    } finally {
        client.release();
    }
});

router.get('/dat-tien-ich', async (req, res, next) => {
    try {
        const params = [];
        const conditions = [];
        if (req.nguoiDung.vaiTro === 'CU_DAN') {
            params.push(req.nguoiDung.id);
            conditions.push(`dti.nguoi_dung_id = $${params.length}`);
        } else if (req.nguoiDung.vaiTro !== 'QUAN_LY') {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền thực hiện' });
        }
        if (req.query.trangThai !== undefined) {
            if (!['DA_DAT', 'DA_HUY'].includes(req.query.trangThai)) {
                return res.status(400).json({ thanhCong: false, loi: 'Trạng thái đặt tiện ích không hợp lệ' });
            }
            params.push(req.query.trangThai);
            conditions.push(`dti.trang_thai = $${params.length}`);
        }
        if (req.query.canHoId !== undefined && req.nguoiDung.vaiTro === 'QUAN_LY') {
            if (!/^[1-9]\d*$/.test(req.query.canHoId)) {
                return res.status(400).json({ thanhCong: false, loi: 'ID căn hộ không hợp lệ' });
            }
            params.push(Number(req.query.canHoId));
            conditions.push(`dti.can_ho_id = $${params.length}`);
        }
        const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
        const result = await truyVan(
            `SELECT dti.id, dti.nguoi_dung_id, nd.ho_ten, dti.can_ho_id, c.ma_can_ho,
                    dti.khung_gio_id, ti.id AS tien_ich_id, ti.ten AS ten_tien_ich,
                    kg.bat_dau, kg.ket_thuc, dti.so_luong, dti.trang_thai, dti.tao_luc, dti.huy_luc
             FROM dat_tien_ich dti
             JOIN nguoi_dung nd ON nd.id = dti.nguoi_dung_id
             LEFT JOIN can_ho c ON c.id = dti.can_ho_id
             JOIN khung_gio_tien_ich kg ON kg.id = dti.khung_gio_id
             JOIN tien_ich ti ON ti.id = kg.tien_ich_id
             ${where}
             ORDER BY kg.bat_dau DESC, dti.id DESC`,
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
                tienIchId: row.tien_ich_id,
                tenTienIch: row.ten_tien_ich,
                batDau: row.bat_dau,
                ketThuc: row.ket_thuc,
                soLuong: row.so_luong,
                trangThai: row.trang_thai,
                taoLuc: row.tao_luc,
                huyLuc: row.huy_luc,
            })),
        });
    } catch (error) {
        next(error);
    }
});

router.delete('/dat-tien-ich/:id', validateId, async (req, res, next) => {
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        const booking = await client.query(
            `SELECT dti.id, dti.nguoi_dung_id, dti.trang_thai, kg.bat_dau
             FROM dat_tien_ich dti
             JOIN khung_gio_tien_ich kg ON kg.id = dti.khung_gio_id
             WHERE dti.id = $1
             FOR UPDATE OF dti, kg`,
            [req.params.id],
        );
        if (booking.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy lượt đặt' });
        }
        const row = booking.rows[0];
        if (req.nguoiDung.vaiTro !== 'QUAN_LY' && (
            req.nguoiDung.vaiTro !== 'CU_DAN' || row.nguoi_dung_id !== req.nguoiDung.id
        )) {
            await client.query('ROLLBACK');
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền hủy lượt đặt này' });
        }
        if (row.trang_thai !== 'DA_DAT' || new Date(row.bat_dau).getTime() <= Date.now()) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Không thể hủy lượt đặt đã hủy hoặc khung giờ đã bắt đầu' });
        }
        await client.query(
            `UPDATE dat_tien_ich SET trang_thai = 'DA_HUY', huy_luc = NOW()
             WHERE id = $1`,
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

// ponytail: coi mỗi tòa có một thang chở đồ; thêm cột thang nếu tòa có nhiều thang.
async function elevatorIsBusy(client, slot, statuses) {
    // Khóa dòng tòa nhà để hai yêu cầu cùng lúc không cùng lọt qua bước kiểm tra.
    await client.query('SELECT id FROM toa_nha WHERE id = $1 FOR UPDATE', [slot.buildingId]);
    const result = await client.query(
        `SELECT 1 FROM dang_ky_thang_may dm
         JOIN can_ho c ON c.id = dm.can_ho_id
         WHERE c.toa_nha_id = $1 AND dm.ngay_chuyen = $2::date
           AND dm.gio_bat_dau < $4::time AND dm.gio_ket_thuc > $3::time
           AND dm.trang_thai = ANY($5::text[]) AND dm.id IS DISTINCT FROM $6::int
         LIMIT 1`,
        [slot.buildingId, slot.date, slot.start, slot.end, statuses, slot.id || null],
    );
    return result.rows.length > 0;
}

router.post('/thang-may/dang-ky', choPhep('CU_DAN'), validateBody(validateElevatorRegistration), async (req, res, next) => {
    const client = await pool.connect();
    try {
        const apartment = await residentHasApartment(req.nguoiDung.id, req.body.canHoId, client);
        if (!apartment) {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền đăng ký thang máy cho căn hộ này' });
        }
        if (req.body.ngayChuyen < new Date().toISOString().slice(0, 10)) {
            return res.status(400).json({ thanhCong: false, loi: 'Ngày chuyển không được ở quá khứ' });
        }
        await client.query('BEGIN');
        const busy = await elevatorIsBusy(client, {
            buildingId: apartment.toa_nha_id,
            date: req.body.ngayChuyen,
            start: req.body.gioBatDau,
            end: req.body.gioKetThuc,
        }, ['CHO_DUYET', 'DA_DUYET']);
        if (busy) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Thang máy đã có người đăng ký trong khung giờ này' });
        }
        const result = await client.query(
            `INSERT INTO dang_ky_thang_may
             (nguoi_dung_id, can_ho_id, ngay_chuyen, gio_bat_dau, gio_ket_thuc, ghi_chu)
             VALUES ($1, $2, $3, $4, $5, $6)
             RETURNING *`,
            [req.nguoiDung.id, req.body.canHoId, req.body.ngayChuyen, req.body.gioBatDau, req.body.gioKetThuc, req.body.ghiChu || null],
        );
        await client.query('COMMIT');
        res.status(201).json({ thanhCong: true, duLieu: mapElevator(result.rows[0]) });
    } catch (error) {
        await client.query('ROLLBACK');
        next(error);
    } finally {
        client.release();
    }
});

router.get('/thang-may/dang-ky', async (req, res, next) => {
    try {
        const params = [];
        let where = '';
        if (req.nguoiDung.vaiTro === 'CU_DAN') {
            params.push(req.nguoiDung.id);
            where = 'WHERE dm.nguoi_dung_id = $1';
        } else if (req.nguoiDung.vaiTro !== 'QUAN_LY') {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền thực hiện' });
        }
        const result = await truyVan(
            `SELECT dm.*, c.ma_can_ho
             FROM dang_ky_thang_may dm JOIN can_ho c ON c.id = dm.can_ho_id
             ${where}
             ORDER BY dm.ngay_chuyen DESC, dm.gio_bat_dau`,
            params,
        );
        res.json({ thanhCong: true, duLieu: result.rows.map(mapElevator) });
    } catch (error) {
        next(error);
    }
});

async function decideElevator(req, res, next, status) {
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        const registration = (await client.query(
            `SELECT dm.id, dm.trang_thai, dm.ngay_chuyen::text AS date, dm.gio_bat_dau AS start,
                    dm.gio_ket_thuc AS end, c.toa_nha_id AS "buildingId"
             FROM dang_ky_thang_may dm JOIN can_ho c ON c.id = dm.can_ho_id
             WHERE dm.id = $1 FOR UPDATE OF dm`,
            [req.params.id],
        )).rows[0];
        if (!registration || registration.trang_thai !== 'CHO_DUYET') {
            await client.query('ROLLBACK');
            return res.status(registration ? 409 : 404).json({
                thanhCong: false,
                loi: registration ? 'Đăng ký không còn chờ duyệt' : 'Không tìm thấy đăng ký thang máy',
            });
        }
        // Đăng ký tạo trước khi có bước chặn vẫn có thể trùng giờ.
        if (status === 'DA_DUYET' && await elevatorIsBusy(client, registration, ['DA_DUYET'])) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Trùng giờ với một đăng ký thang máy đã duyệt' });
        }
        const result = await client.query(
            `UPDATE dang_ky_thang_may
             SET trang_thai = $1, duyet_boi = $2, duyet_luc = NOW()
             WHERE id = $3
             RETURNING *`,
            [status, req.nguoiDung.id, req.params.id],
        );
        await client.query('COMMIT');
        res.json({ thanhCong: true, duLieu: mapElevator(result.rows[0]) });
    } catch (error) {
        await client.query('ROLLBACK');
        next(error);
    } finally {
        client.release();
    }
}

router.patch('/thang-may/dang-ky/:id/duyet', choPhep('QUAN_LY'), validateId, (req, res, next) => decideElevator(req, res, next, 'DA_DUYET'));
router.patch('/thang-may/dang-ky/:id/tu-choi', choPhep('QUAN_LY'), validateId, (req, res, next) => decideElevator(req, res, next, 'TU_CHOI'));

router.post('/khach-tham', choPhep('CU_DAN'), validateBody(validateVisitor), async (req, res, next) => {
    try {
        if (!await residentHasApartment(req.nguoiDung.id, req.body.canHoId)) {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền khai báo khách cho căn hộ này' });
        }
        if (Date.parse(req.body.batDau) < Date.now()) {
            return res.status(400).json({ thanhCong: false, loi: 'Thời gian bắt đầu không được ở quá khứ' });
        }
        const result = await truyVan(
            `INSERT INTO khach_tham
             (nguoi_dung_id, can_ho_id, ten_khach, giay_to, bat_dau, ket_thuc, ghi_chu)
             VALUES ($1, $2, $3, $4, $5, $6, $7)
             RETURNING *`,
            [req.nguoiDung.id, req.body.canHoId, req.body.tenKhach.trim(), req.body.giayTo || null, req.body.batDau, req.body.ketThuc, req.body.ghiChu || null],
        );
        res.status(201).json({ thanhCong: true, duLieu: mapVisitor(result.rows[0]) });
    } catch (error) {
        next(error);
    }
});

router.get('/khach-tham', async (req, res, next) => {
    try {
        const params = [];
        let where = '';
        if (req.nguoiDung.vaiTro === 'CU_DAN') {
            params.push(req.nguoiDung.id);
            where = 'WHERE kt.nguoi_dung_id = $1';
        } else if (req.nguoiDung.vaiTro !== 'QUAN_LY') {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền thực hiện' });
        }
        const result = await truyVan(
            `SELECT kt.*, c.ma_can_ho
             FROM khach_tham kt JOIN can_ho c ON c.id = kt.can_ho_id
             ${where}
             ORDER BY kt.bat_dau DESC`,
            params,
        );
        res.json({ thanhCong: true, duLieu: result.rows.map(mapVisitor) });
    } catch (error) {
        next(error);
    }
});

router.patch('/khach-tham/:id/trang-thai', choPhep('QUAN_LY'), validateId, validateBody(validateVisitorStatus), async (req, res, next) => {
    try {
        const previous = req.body.trangThai === 'DA_VAO' ? 'DA_DANG_KY' : 'DA_VAO';
        const result = await truyVan(
            `UPDATE khach_tham kt SET trang_thai = $1
             FROM can_ho c
             WHERE kt.id = $2 AND kt.trang_thai = $3 AND c.id = kt.can_ho_id
             RETURNING kt.*, c.ma_can_ho`,
            [req.body.trangThai, req.params.id, previous],
        );
        if (result.rows.length === 0) {
            const exists = await truyVan('SELECT 1 FROM khach_tham WHERE id = $1', [req.params.id]);
            return res.status(exists.rows.length ? 409 : 404).json({
                thanhCong: false,
                loi: exists.rows.length ? 'Khách phải vào trước rồi mới ra, mỗi bước một lần' : 'Không tìm thấy khách',
            });
        }
        res.json({ thanhCong: true, duLieu: mapVisitor(result.rows[0]) });
    } catch (error) {
        next(error);
    }
});

router.post('/dang-ky-dich-vu', choPhep('CU_DAN'), validateBody(validateServiceRegistration), async (req, res, next) => {
    try {
        if (!await residentHasApartment(req.nguoiDung.id, req.body.canHoId)) {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền đăng ký dịch vụ cho căn hộ này' });
        }
        const result = await truyVan(
            `INSERT INTO dang_ky_dich_vu (nguoi_dung_id, can_ho_id, ten_dich_vu, mo_ta)
             VALUES ($1, $2, $3, $4)
             RETURNING *`,
            [req.nguoiDung.id, req.body.canHoId, req.body.tenDichVu.trim(), req.body.moTa || null],
        );
        res.status(201).json({ thanhCong: true, duLieu: mapServiceRegistration(result.rows[0]) });
    } catch (error) {
        next(error);
    }
});

router.get('/dang-ky-dich-vu', async (req, res, next) => {
    try {
        const params = [];
        let where = '';
        if (req.nguoiDung.vaiTro === 'CU_DAN') {
            params.push(req.nguoiDung.id);
            where = 'WHERE dk.nguoi_dung_id = $1';
        } else if (req.nguoiDung.vaiTro !== 'QUAN_LY') {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền thực hiện' });
        }
        const result = await truyVan(
            `SELECT dk.*, c.ma_can_ho
             FROM dang_ky_dich_vu dk JOIN can_ho c ON c.id = dk.can_ho_id
             ${where}
             ORDER BY dk.tao_luc DESC`,
            params,
        );
        res.json({ thanhCong: true, duLieu: result.rows.map(mapServiceRegistration) });
    } catch (error) {
        next(error);
    }
});

async function decideService(req, res, next, status) {
    try {
        const result = await truyVan(
            `UPDATE dang_ky_dich_vu
             SET trang_thai = $1, duyet_boi = $2, duyet_luc = NOW()
             WHERE id = $3 AND trang_thai = 'CHO_DUYET'
             RETURNING *`,
            [status, req.nguoiDung.id, req.params.id],
        );
        if (result.rows.length === 0) {
            const exists = await truyVan('SELECT 1 FROM dang_ky_dich_vu WHERE id = $1', [req.params.id]);
            return res.status(exists.rows.length ? 409 : 404).json({
                thanhCong: false,
                loi: exists.rows.length ? 'Đăng ký dịch vụ không còn chờ duyệt' : 'Không tìm thấy đăng ký dịch vụ',
            });
        }
        res.json({ thanhCong: true, duLieu: mapServiceRegistration(result.rows[0]) });
    } catch (error) {
        next(error);
    }
}

router.patch('/dang-ky-dich-vu/:id/duyet', choPhep('QUAN_LY'), validateId, (req, res, next) => decideService(req, res, next, 'DA_DUYET'));
router.patch('/dang-ky-dich-vu/:id/tu-choi', choPhep('QUAN_LY'), validateId, (req, res, next) => decideService(req, res, next, 'TU_CHOI'));

module.exports = router;
