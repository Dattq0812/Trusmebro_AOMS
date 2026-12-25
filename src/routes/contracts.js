const express = require('express');
const crypto = require('node:crypto');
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
const MAX_CONTRACT_PDF_BYTES = 10 * 1024 * 1024;
const contractSelect = `
    SELECT hd.id, hd.ma_hop_dong, hd.can_ho_id, c.ma_can_ho, c.toa_nha_id, t.ten AS ten_toa_nha,
           hd.nguoi_cho_thue_id, owner.ho_ten AS ten_chu_so_huu,
           hd.nguoi_thue_id, nd.ho_ten AS ten_nguoi_thue, nd.email AS email_nguoi_thue,
           hd.ngay_bat_dau, hd.ngay_ket_thuc, hd.tien_thue, hd.tien_dat_coc,
           hd.dieu_khoan, hd.ten_ben_cho_thue, hd.sdt_ben_cho_thue,
           hd.email_ben_cho_thue, hd.dia_chi_ben_cho_thue,
           hd.ngay_phat_hanh, hd.ngay_den_han, hd.trang_thai,
           hd.ky_boi, hd.ky_luc, hd.cham_dut_boi, hd.cham_dut_luc,
           hd.ly_do_cham_dut, hd.tao_boi, hd.tao_luc,
           document.sha256 AS pdf_sha256, document.file_size AS pdf_size,
           document.tai_len_luc AS pdf_tai_len_luc,
           document.chu_so_huu_xac_nhan_boi,
           document.chu_so_huu_xac_nhan_luc,
           document.nguoi_thue_xac_nhan_boi,
           document.nguoi_thue_xac_nhan_luc
    FROM hop_dong_thue hd
    JOIN can_ho c ON c.id = hd.can_ho_id
    JOIN toa_nha t ON t.id = c.toa_nha_id
    JOIN nguoi_dung nd ON nd.id = hd.nguoi_thue_id
    LEFT JOIN nguoi_dung owner ON owner.id = hd.nguoi_cho_thue_id
    LEFT JOIN hop_dong_tai_lieu document ON document.hop_dong_id = hd.id
`;

function mapContract(row) {
    return {
        id: row.id,
        maHopDong: row.ma_hop_dong,
        canHoId: row.can_ho_id,
        maCanHo: row.ma_can_ho,
        toaNhaId: row.toa_nha_id,
        tenToaNha: row.ten_toa_nha,
        nguoiChoThueId: row.nguoi_cho_thue_id,
        tenChuSoHuu: row.ten_chu_so_huu,
        nguoiThueId: row.nguoi_thue_id,
        tenNguoiThue: row.ten_nguoi_thue,
        emailNguoiThue: row.email_nguoi_thue,
        ngayBatDau: row.ngay_bat_dau,
        ngayKetThuc: row.ngay_ket_thuc,
        tienThue: row.tien_thue,
        tienDatCoc: row.tien_dat_coc,
        dieuKhoan: row.dieu_khoan,
        tenBenChoThue: row.ten_ben_cho_thue,
        sdtBenChoThue: row.sdt_ben_cho_thue,
        emailBenChoThue: row.email_ben_cho_thue,
        diaChiBenChoThue: row.dia_chi_ben_cho_thue,
        ngayPhatHanh: row.ngay_phat_hanh,
        ngayDenHan: row.ngay_den_han,
        trangThai: row.trang_thai,
        kyBoi: row.ky_boi,
        kyLuc: row.ky_luc,
        chamDutBoi: row.cham_dut_boi,
        chamDutLuc: row.cham_dut_luc,
        lyDoChamDut: row.ly_do_cham_dut,
        pdfSha256: row.pdf_sha256 ? row.pdf_sha256.trim() : null,
        pdfDungLuong: row.pdf_size,
        pdfTaiLenLuc: row.pdf_tai_len_luc,
        chuSoHuuXacNhanBoi: row.chu_so_huu_xac_nhan_boi,
        chuSoHuuXacNhanLuc: row.chu_so_huu_xac_nhan_luc,
        nguoiThueXacNhanBoi: row.nguoi_thue_xac_nhan_boi,
        nguoiThueXacNhanLuc: row.nguoi_thue_xac_nhan_luc,
        pdfDaXacNhan: Boolean(row.chu_so_huu_xac_nhan_luc && row.nguoi_thue_xac_nhan_luc),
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
            where = 'WHERE hd.nguoi_thue_id = $1 OR hd.nguoi_cho_thue_id = $1';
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
             (can_ho_id, nguoi_thue_id, nguoi_cho_thue_id, ngay_bat_dau, ngay_ket_thuc, tien_thue,
              ngay_phat_hanh, ngay_den_han, tao_boi, tien_dat_coc, dieu_khoan,
              ten_ben_cho_thue, sdt_ben_cho_thue, email_ben_cho_thue, dia_chi_ben_cho_thue)
             SELECT $1, nd.id, owner.id, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14
             FROM nguoi_dung nd
             JOIN nguoi_dung owner ON owner.id = $15 AND owner.vai_tro = 'CU_DAN'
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
                     AND EXISTS (
                         SELECT 1 FROM cu_dan cd
                         WHERE cd.can_ho_id = $1 AND cd.nguoi_dung_id = owner.id
                           AND cd.vai_tro_cu_dan = 'CHU_SO_HUU'
                           AND cd.bat_dau <= $3::date
                           AND (
                               cd.ket_thuc IS NULL
                               OR ($4::date IS NOT NULL AND cd.ket_thuc >= $4::date)
                           )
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
                req.body.tienDatCoc === undefined ? 0 : req.body.tienDatCoc,
                req.body.dieuKhoan ? req.body.dieuKhoan.trim() : null,
                req.body.tenBenChoThue ? req.body.tenBenChoThue.trim() : null,
                req.body.sdtBenChoThue ? req.body.sdtBenChoThue.trim() : null,
                req.body.emailBenChoThue ? req.body.emailBenChoThue.trim() : null,
                req.body.diaChiBenChoThue ? req.body.diaChiBenChoThue.trim() : null,
                req.body.nguoiChoThueId,
            ],
        );
        if (result.rows.length === 0) {
            const apartment = await truyVan('SELECT 1 FROM can_ho WHERE id = $1', [req.body.canHoId]);
            if (apartment.rows.length === 0) {
                return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy căn hộ' });
            }
            return res.status(400).json({ thanhCong: false, loi: 'Chủ sở hữu hoặc người thuê chưa được gán vào căn hộ trong thời hạn hợp đồng' });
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
            && (req.nguoiDung.vaiTro !== 'CU_DAN'
                || (contract.nguoi_thue_id !== req.nguoiDung.id
                    && contract.nguoi_cho_thue_id !== req.nguoiDung.id))) {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền xem hợp đồng này' });
        }
        res.json({ thanhCong: true, duLieu: mapContract(contract) });
    } catch (error) {
        next(error);
    }
});

router.put(
    '/:id/tai-lieu',
    choPhep('QUAN_LY'),
    validateId,
    express.raw({ type: 'application/pdf', limit: MAX_CONTRACT_PDF_BYTES }),
    async (req, res, next) => {
        const pdf = req.body;
        if (!Buffer.isBuffer(pdf) || pdf.length === 0) {
            return res.status(415).json({ thanhCong: false, loi: 'Gửi tệp với Content-Type application/pdf' });
        }
        const pdfHeader = pdf.subarray(0, 5).toString('ascii');
        const pdfTail = pdf.subarray(Math.max(0, pdf.length - 1024)).toString('latin1');
        if (pdfHeader !== '%PDF-' || !pdfTail.includes('%%EOF')) {
            return res.status(400).json({ thanhCong: false, loi: 'Tệp tải lên không phải PDF hợp lệ' });
        }

        const client = await pool.connect();
        try {
            await client.query('BEGIN');
            const contract = await client.query(
                'SELECT trang_thai FROM hop_dong_thue WHERE id = $1 FOR UPDATE',
                [req.params.id],
            );
            if (contract.rowCount === 0) {
                await client.query('ROLLBACK');
                return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy hợp đồng' });
            }
            if (contract.rows[0].trang_thai !== 'NHAP') {
                await client.query('ROLLBACK');
                return res.status(409).json({ thanhCong: false, loi: 'Chỉ có thể đính kèm PDF cho hợp đồng bản nháp' });
            }
            const existing = await client.query(
                `SELECT chu_so_huu_xac_nhan_luc, nguoi_thue_xac_nhan_luc
                 FROM hop_dong_tai_lieu WHERE hop_dong_id = $1 FOR UPDATE`,
                [req.params.id],
            );
            if (existing.rowCount > 0
                && (existing.rows[0].chu_so_huu_xac_nhan_luc || existing.rows[0].nguoi_thue_xac_nhan_luc)) {
                await client.query('ROLLBACK');
                return res.status(409).json({ thanhCong: false, loi: 'Không thể thay PDF sau khi một bên đã xác nhận' });
            }
            await client.query(
                `INSERT INTO hop_dong_tai_lieu
                 (hop_dong_id, pdf_data, sha256, file_size, tai_len_boi)
                 VALUES ($1, $2, $3, $4, $5)
                 ON CONFLICT (hop_dong_id) DO UPDATE
                 SET pdf_data = EXCLUDED.pdf_data, sha256 = EXCLUDED.sha256,
                     file_size = EXCLUDED.file_size, tai_len_boi = EXCLUDED.tai_len_boi,
                     tai_len_luc = NOW()`,
                [
                    req.params.id,
                    pdf,
                    crypto.createHash('sha256').update(pdf).digest('hex'),
                    pdf.length,
                    req.nguoiDung.id,
                ],
            );
            await client.query('COMMIT');
            res.json({ thanhCong: true, duLieu: mapContract(await loadContract(req.params.id)) });
        } catch (error) {
            await client.query('ROLLBACK');
            next(error);
        } finally {
            client.release();
        }
    },
);

router.get('/:id/tai-lieu', validateId, async (req, res, next) => {
    try {
        const contract = await truyVan(
            `SELECT id, ma_hop_dong, nguoi_cho_thue_id, nguoi_thue_id
             FROM hop_dong_thue WHERE id = $1`,
            [req.params.id],
        );
        if (contract.rowCount === 0) {
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy hợp đồng' });
        }
        const row = contract.rows[0];
        if (req.nguoiDung.vaiTro !== 'QUAN_LY'
            && req.nguoiDung.id !== row.nguoi_cho_thue_id
            && req.nguoiDung.id !== row.nguoi_thue_id) {
            return res.status(403).json({ thanhCong: false, loi: 'Không có quyền xem PDF hợp đồng này' });
        }
        const document = await truyVan(
            'SELECT pdf_data FROM hop_dong_tai_lieu WHERE hop_dong_id = $1',
            [req.params.id],
        );
        if (document.rowCount === 0) {
            return res.status(404).json({ thanhCong: false, loi: 'Hợp đồng chưa có PDF đính kèm' });
        }
        res.set({
            'Content-Type': 'application/pdf',
            'Content-Disposition': `attachment; filename="${row.ma_hop_dong}.pdf"`,
            'Cache-Control': 'private, no-store',
        });
        res.send(document.rows[0].pdf_data);
    } catch (error) {
        next(error);
    }
});

router.post('/:id/xac-nhan', validateId, async (req, res, next) => {
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        const contract = await client.query(
            `SELECT trang_thai, nguoi_cho_thue_id, nguoi_thue_id
             FROM hop_dong_thue WHERE id = $1 FOR UPDATE`,
            [req.params.id],
        );
        if (contract.rowCount === 0) {
            await client.query('ROLLBACK');
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy hợp đồng' });
        }
        const row = contract.rows[0];
        if (row.trang_thai !== 'NHAP') {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Chỉ có thể xác nhận hợp đồng bản nháp' });
        }
        const party = req.nguoiDung.id === row.nguoi_cho_thue_id ? 'owner'
            : req.nguoiDung.id === row.nguoi_thue_id ? 'tenant'
                : null;
        if (!party) {
            await client.query('ROLLBACK');
            return res.status(403).json({ thanhCong: false, loi: 'Chỉ chủ sở hữu hoặc người thuê trong hợp đồng mới được xác nhận' });
        }
        const document = await client.query(
            'SELECT id FROM hop_dong_tai_lieu WHERE hop_dong_id = $1 FOR UPDATE',
            [req.params.id],
        );
        if (document.rowCount === 0) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Cần đính kèm PDF trước khi xác nhận hợp đồng' });
        }
        const confirmation = party === 'owner'
            ? `UPDATE hop_dong_tai_lieu
               SET chu_so_huu_xac_nhan_boi = COALESCE(chu_so_huu_xac_nhan_boi, $1),
                   chu_so_huu_xac_nhan_luc = COALESCE(chu_so_huu_xac_nhan_luc, NOW())
               WHERE hop_dong_id = $2`
            : `UPDATE hop_dong_tai_lieu
               SET nguoi_thue_xac_nhan_boi = COALESCE(nguoi_thue_xac_nhan_boi, $1),
                   nguoi_thue_xac_nhan_luc = COALESCE(nguoi_thue_xac_nhan_luc, NOW())
               WHERE hop_dong_id = $2`;
        await client.query(confirmation, [req.nguoiDung.id, req.params.id]);
        await client.query('COMMIT');
        res.json({ thanhCong: true, duLieu: mapContract(await loadContract(req.params.id)) });
    } catch (error) {
        await client.query('ROLLBACK');
        next(error);
    } finally {
        client.release();
    }
});

router.patch('/:id', choPhep('QUAN_LY'), validateId, validateBody(validateContractUpdate), async (req, res, next) => {
    const fields = {
        ngayBatDau: 'ngay_bat_dau',
        ngayKetThuc: 'ngay_ket_thuc',
        tienThue: 'tien_thue',
        ngayPhatHanh: 'ngay_phat_hanh',
        ngayDenHan: 'ngay_den_han',
        tienDatCoc: 'tien_dat_coc',
        dieuKhoan: 'dieu_khoan',
        tenBenChoThue: 'ten_ben_cho_thue',
        sdtBenChoThue: 'sdt_ben_cho_thue',
        emailBenChoThue: 'email_ben_cho_thue',
        diaChiBenChoThue: 'dia_chi_ben_cho_thue',
        nguoiChoThueId: 'nguoi_cho_thue_id',
    };
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        const current = await client.query(
            `SELECT id, can_ho_id, nguoi_thue_id, nguoi_cho_thue_id,
                    trang_thai, ngay_bat_dau, ngay_ket_thuc
             FROM hop_dong_thue WHERE id = $1 FOR UPDATE`,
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
        const documentConfirmation = await client.query(
            `SELECT 1 FROM hop_dong_tai_lieu
             WHERE hop_dong_id = $1
               AND (chu_so_huu_xac_nhan_luc IS NOT NULL OR nguoi_thue_xac_nhan_luc IS NOT NULL)`,
            [req.params.id],
        );
        if (documentConfirmation.rowCount > 0) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Không thể sửa hợp đồng sau khi một bên đã xác nhận PDF' });
        }
        const nextStart = req.body.ngayBatDau || current.rows[0].ngay_bat_dau;
        const nextEnd = req.body.ngayKetThuc === undefined
            ? current.rows[0].ngay_ket_thuc
            : req.body.ngayKetThuc;
        if (nextEnd && nextEnd < nextStart) {
            await client.query('ROLLBACK');
            return res.status(400).json({ thanhCong: false, loi: 'Ngày kết thúc phải từ ngày bắt đầu trở đi' });
        }
        const nextLessorId = req.body.nguoiChoThueId || current.rows[0].nguoi_cho_thue_id;
        if (nextLessorId && nextLessorId === current.rows[0].nguoi_thue_id) {
            await client.query('ROLLBACK');
            return res.status(400).json({ thanhCong: false, loi: 'Chủ sở hữu và người thuê phải là hai tài khoản khác nhau' });
        }
        if (req.body.nguoiChoThueId !== undefined) {
            const owner = await client.query(
                `SELECT 1
                 FROM cu_dan cd
                 JOIN nguoi_dung nd ON nd.id = cd.nguoi_dung_id
                 WHERE cd.can_ho_id = $1 AND cd.nguoi_dung_id = $2
                   AND nd.vai_tro = 'CU_DAN' AND cd.vai_tro_cu_dan = 'CHU_SO_HUU'
                   AND cd.bat_dau <= $3::date
                   AND (cd.ket_thuc IS NULL OR ($4::date IS NOT NULL AND cd.ket_thuc >= $4::date))`,
                [current.rows[0].can_ho_id, nextLessorId, nextStart, nextEnd],
            );
            if (owner.rowCount === 0) {
                await client.query('ROLLBACK');
                return res.status(400).json({ thanhCong: false, loi: 'Chủ sở hữu chưa được gán vào căn hộ trong thời hạn hợp đồng' });
            }
        }
        const values = [];
        const assignments = [];
        for (const [field, column] of Object.entries(fields)) {
            if (req.body[field] !== undefined) {
                values.push(typeof req.body[field] === 'string' ? req.body[field].trim() : req.body[field]);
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
        const documentConfirmation = await client.query(
            `SELECT 1 FROM hop_dong_tai_lieu
             WHERE hop_dong_id = $1
               AND chu_so_huu_xac_nhan_luc IS NOT NULL
               AND nguoi_thue_xac_nhan_luc IS NOT NULL
             FOR UPDATE`,
            [req.params.id],
        );
        if (documentConfirmation.rowCount === 0) {
            await client.query('ROLLBACK');
            return res.status(409).json({ thanhCong: false, loi: 'Cần PDF và xác nhận của cả chủ sở hữu lẫn người thuê trước khi ký' });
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
            `UPDATE hop_dong_thue
             SET trang_thai = 'DA_KY', ky_boi = $2, ky_luc = NOW()
             WHERE id = $1`,
            [req.params.id, req.nguoiDung.id],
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
                 cham_dut_luc = NOW(), ly_do_cham_dut = $2, cham_dut_boi = $3
             WHERE id = $4 AND trang_thai = 'DA_KY' AND ngay_bat_dau <= $1::date
               AND (ngay_ket_thuc IS NULL OR ngay_ket_thuc >= $1::date)
             RETURNING id`,
            [req.body.ngayChamDut, req.body.lyDo ? req.body.lyDo.trim() : null, req.nguoiDung.id, req.params.id],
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
