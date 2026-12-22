const express = require('express');
const { pool, truyVan } = require('../db');
const { xacThuc, choPhep } = require('../middleware/auth');
const { validateBody } = require('../middleware/validate');
const {
    validateContract,
    validateContractUpdate,
    validateTermination,
} = require('../validators/contracts');
const { validateId } = require('../validators/services');

const router = express.Router();
const contractSelect = `
    SELECT hd.id, hd.can_ho_id, c.ma_can_ho, c.toa_nha_id, t.ten AS ten_toa_nha,
           hd.nguoi_thue_id, nd.ho_ten AS ten_nguoi_thue, nd.email AS email_nguoi_thue,
           hd.ngay_bat_dau, hd.ngay_ket_thuc, hd.tien_thue, hd.ngay_phat_hanh,
           hd.ngay_den_han, hd.trang_thai, hd.ky_luc, hd.cham_dut_luc,
           hd.ly_do_cham_dut, hd.tao_boi, hd.tao_luc
    FROM hop_dong_thue hd
    JOIN can_ho c ON c.id = hd.can_ho_id
    JOIN toa_nha t ON t.id = c.toa_nha_id
    JOIN nguoi_dung nd ON nd.id = hd.nguoi_thue_id
`;

function mapContract(row) {
    return {
        id: row.id,
        canHoId: row.can_ho_id,
        maCanHo: row.ma_can_ho,
        toaNhaId: row.toa_nha_id,
        tenToaNha: row.ten_toa_nha,
        nguoiThueId: row.nguoi_thue_id,
        tenNguoiThue: row.ten_nguoi_thue,
        emailNguoiThue: row.email_nguoi_thue,
        ngayBatDau: row.ngay_bat_dau,
        ngayKetThuc: row.ngay_ket_thuc,
        tienThue: row.tien_thue,
        ngayPhatHanh: row.ngay_phat_hanh,
        ngayDenHan: row.ngay_den_han,
        trangThai: row.trang_thai,
        kyLuc: row.ky_luc,
        chamDutLuc: row.cham_dut_luc,
        lyDoChamDut: row.ly_do_cham_dut,
        taoBoi: row.tao_boi,
        taoLuc: row.tao_luc,
    };
}

async function loadContract(id) {
    const result = await truyVan(`${contractSelect} WHERE hd.id = $1`, [id]);
    return result.rows[0] || null;
}

router.use(xacThuc);

router.get('/', async (req, res, next) => {
    try {
        if (!['QUAN_LY', 'CU_DAN'].includes(req.nguoiDung.vaiTro)) {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền thực hiện' });
        }
        const params = [];
        let where = '';
        if (req.nguoiDung.vaiTro === 'CU_DAN') {
            params.push(req.nguoiDung.id);
            where = 'WHERE hd.nguoi_thue_id = $1';
        } else if (req.query.canHoId !== undefined) {
            if (!/^[1-9]\d*$/.test(req.query.canHoId)) {
                return res.status(400).json({ thanhCong: false, loi: 'ID căn hộ không hợp lệ' });
            }
            params.push(Number(req.query.canHoId));
            where = `WHERE hd.can_ho_id = $${params.length}`;
        }
        const result = await truyVan(
            `${contractSelect} ${where} ORDER BY hd.ngay_bat_dau DESC, hd.id DESC`,
            params,
        );
        res.json({ thanhCong: true, duLieu: result.rows.map(mapContract) });
    } catch (error) {
        next(error);
    }
});

router.post('/', choPhep('QUAN_LY'), validateBody(validateContract), async (req, res, next) => {
    try {
        const result = await truyVan(
            `INSERT INTO hop_dong_thue
             (can_ho_id, nguoi_thue_id, ngay_bat_dau, ngay_ket_thuc, tien_thue,
              ngay_phat_hanh, ngay_den_han, tao_boi)
             SELECT $1, nd.id, $3, $4, $5, $6, $7, $8
             FROM nguoi_dung nd
             WHERE nd.id = $2 AND nd.vai_tro = 'CU_DAN'
               AND EXISTS (
                   SELECT 1 FROM cu_dan cd
                   WHERE cd.can_ho_id = $1 AND cd.nguoi_dung_id = nd.id
                     AND cd.vai_tro_cu_dan = 'NGUOI_THUE'
                     AND cd.bat_dau <= $3::date
                     AND (
                         cd.ket_thuc IS NULL
                         OR ($4::date IS NOT NULL AND cd.ket_thuc >= $4::date)
                     )
               )
             RETURNING id`,
            [
                req.body.canHoId,
                req.body.nguoiThueId,
                req.body.ngayBatDau,
                req.body.ngayKetThuc || null,
                req.body.tienThue,
                req.body.ngayPhatHanh || 1,
                req.body.ngayDenHan || 10,
                req.nguoiDung.id,
            ],
        );
        if (result.rows.length === 0) {
            const apartment = await truyVan('SELECT 1 FROM can_ho WHERE id = $1', [req.body.canHoId]);
            if (apartment.rows.length === 0) {
                return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy căn hộ' });
            }
            return res.status(400).json({ thanhCong: false, loi: 'Người thuê chưa được gán vào căn hộ trong thời hạn hợp đồng' });
        }
        res.status(201).json({ thanhCong: true, duLieu: mapContract(await loadContract(result.rows[0].id)) });
    } catch (error) {
        next(error);
    }
});

router.get('/:id', validateId, async (req, res, next) => {
    try {
        const contract = await loadContract(req.params.id);
        if (!contract) {
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy hợp đồng' });
        }
        if (req.nguoiDung.vaiTro !== 'QUAN_LY'
            && (req.nguoiDung.vaiTro !== 'CU_DAN' || contract.nguoi_thue_id !== req.nguoiDung.id)) {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền xem hợp đồng này' });
        }
        res.json({ thanhCong: true, duLieu: mapContract(contract) });
    } catch (error) {
        next(error);
    }
});

router.patch('/:id', choPhep('QUAN_LY'), validateId, validateBody(validateContractUpdate), async (req, res, next) => {
    const fields = {
        ngayBatDau: 'ngay_bat_dau',
        ngayKetThuc: 'ngay_ket_thuc',
        tienThue: 'tien_thue',
        ngayPhatHanh: 'ngay_phat_hanh',
        ngayDenHan: 'ngay_den_han',
    };
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        const current = await client.query(
            'SELECT id, trang_thai, ngay_bat_dau, ngay_ket_thuc FROM hop_dong_thue WHERE id = $1 FOR UPDATE',
            [req.params.id],
        );
        if (current.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy hợp đồng' });
        }
        if (current.rows[0].trang_thai !== 'NHAP') {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Chỉ hợp đồng bản nháp mới được chỉnh sửa' });
        }
        const nextStart = req.body.ngayBatDau || current.rows[0].ngay_bat_dau;
        const nextEnd = req.body.ngayKetThuc === undefined
            ? current.rows[0].ngay_ket_thuc
            : req.body.ngayKetThuc;
        if (nextEnd && nextEnd < nextStart) {
            await client.query('ROLLBACK');
            return res.status(400).json({ thanhCong: false, loi: 'Ngày kết thúc phải từ ngày bắt đầu trở đi' });
        }
        const values = [];
        const assignments = [];
        for (const [field, column] of Object.entries(fields)) {
            if (req.body[field] !== undefined) {
                values.push(req.body[field]);
                assignments.push(`${column} = $${values.length}`);
            }
        }
        values.push(req.params.id);
        await client.query(
            `UPDATE hop_dong_thue SET ${assignments.join(', ')} WHERE id = $${values.length}`,
            values,
        );
        await client.query('COMMIT');
        res.json({ thanhCong: true, duLieu: mapContract(await loadContract(req.params.id)) });
    } catch (error) {
        await client.query('ROLLBACK');
        next(error);
    } finally {
        client.release();
    }
});

router.post('/:id/ky', choPhep('QUAN_LY'), validateId, async (req, res, next) => {
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        const contractResult = await client.query(
            'SELECT * FROM hop_dong_thue WHERE id = $1 FOR UPDATE',
            [req.params.id],
        );
        if (contractResult.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy hợp đồng' });
        }
        const contract = contractResult.rows[0];
        if (contract.trang_thai !== 'NHAP') {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Hợp đồng không ở trạng thái bản nháp' });
        }
        await client.query('SELECT id FROM can_ho WHERE id = $1 FOR UPDATE', [contract.can_ho_id]);
        const resident = await client.query(
            `SELECT 1 FROM cu_dan
             WHERE can_ho_id = $1 AND nguoi_dung_id = $2
               AND vai_tro_cu_dan = 'NGUOI_THUE'
               AND bat_dau <= $3::date
               AND (
                   ket_thuc IS NULL
                   OR ($4::date IS NOT NULL AND ket_thuc >= $4::date)
               )`,
            [contract.can_ho_id, contract.nguoi_thue_id, contract.ngay_bat_dau, contract.ngay_ket_thuc],
        );
        if (resident.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Quan hệ người thuê không còn hiệu lực vào ngày bắt đầu hợp đồng' });
        }
        const overlap = await client.query(
            `SELECT 1 FROM hop_dong_thue
             WHERE can_ho_id = $1 AND trang_thai IN ('DA_KY', 'DA_CHAM_DUT')
               AND ngay_bat_dau <= COALESCE($3::date, '9999-12-31'::date)
               AND COALESCE(ngay_ket_thuc, '9999-12-31'::date) >= $2::date
             LIMIT 1`,
            [contract.can_ho_id, contract.ngay_bat_dau, contract.ngay_ket_thuc],
        );
        if (overlap.rows.length > 0) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Thời hạn hợp đồng bị trùng với hợp đồng đã ký khác của căn hộ' });
        }
        await client.query(
            `UPDATE hop_dong_thue SET trang_thai = 'DA_KY', ky_luc = NOW()
             WHERE id = $1`,
            [req.params.id],
        );
        await client.query('COMMIT');
        res.json({ thanhCong: true, duLieu: mapContract(await loadContract(req.params.id)) });
    } catch (error) {
        await client.query('ROLLBACK');
        next(error);
    } finally {
        client.release();
    }
});

router.post('/:id/cham-dut', choPhep('QUAN_LY'), validateId, validateBody(validateTermination), async (req, res, next) => {
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        const updated = await client.query(
            `UPDATE hop_dong_thue
             SET trang_thai = 'DA_CHAM_DUT', ngay_ket_thuc = $1,
                 cham_dut_luc = NOW(), ly_do_cham_dut = $2
             WHERE id = $3 AND trang_thai = 'DA_KY' AND ngay_bat_dau <= $1::date
               AND (ngay_ket_thuc IS NULL OR ngay_ket_thuc >= $1::date)
             RETURNING id`,
            [req.body.ngayChamDut, req.body.lyDo ? req.body.lyDo.trim() : null, req.params.id],
        );
        if (updated.rows.length === 0) {
            const exists = await client.query('SELECT 1 FROM hop_dong_thue WHERE id = $1', [req.params.id]);
            await client.query('ROLLBACK');
            return res.status(exists.rows.length ? 409 : 404).json({
                thanhCong: false,
                loi: exists.rows.length ? 'Hợp đồng chưa ký, đã chấm dứt hoặc ngày chấm dứt không hợp lệ' : 'Không tìm thấy hợp đồng',
            });
        }
        await client.query('COMMIT');
        res.json({ thanhCong: true, duLieu: mapContract(await loadContract(req.params.id)) });
    } catch (error) {
        await client.query('ROLLBACK');
        next(error);
    } finally {
        client.release();
    }
});

module.exports = router;
