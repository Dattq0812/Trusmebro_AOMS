const express = require('express');
const { truyVan } = require('../db');
const { xacThuc, choPhep } = require('../middleware/auth');

const router = express.Router();

router.use(xacThuc, choPhep('QUAN_LY'));

router.get('/ky-thuat', async (req, res, next) => {
    try {
        const page = req.query.page === undefined ? 1 : Number(req.query.page);
        const limit = req.query.limit === undefined ? 30 : Number(req.query.limit);
        if (!Number.isInteger(page) || page < 1
            || !Number.isInteger(limit) || limit < 1 || limit > 100) {
            return res.status(400).json({ thanhCong: false, loi: 'Tham số phân trang không hợp lệ' });
        }
        if (req.query.q !== undefined
            && (typeof req.query.q !== 'string' || req.query.q.trim().length > 100)) {
            return res.status(400).json({ thanhCong: false, loi: 'Từ khóa tìm kiếm không hợp lệ' });
        }
        const params = [];
        let where = `WHERE nd.vai_tro = 'KY_THUAT'`;
        if (req.query.q && req.query.q.trim()) {
            params.push(`%${req.query.q.trim()}%`);
            where += ` AND (nd.ho_ten ILIKE $${params.length} OR nd.email ILIKE $${params.length}
                          OR nd.sdt ILIKE $${params.length})`;
        }
        const count = await truyVan(
            `SELECT COUNT(*)::int AS total FROM nguoi_dung nd ${where}`,
            params,
        );
        params.push(limit, (page - 1) * limit);
        const technicians = await truyVan(
            `SELECT nd.id, nd.ho_ten, nd.email, nd.sdt,
                    COUNT(sc.id)::int AS so_su_co_dang_xu_ly
             FROM nguoi_dung nd
             LEFT JOIN phan_cong_su_co pc ON pc.nhan_vien_id = nd.id
                 AND pc.ket_thuc_luc IS NULL
             LEFT JOIN su_co sc ON sc.id = pc.su_co_id
                 AND sc.trang_thai NOT IN ('DA_HOAN_TAT', 'DA_DONG')
             ${where}
             GROUP BY nd.id
             ORDER BY nd.ho_ten, nd.id
             LIMIT $${params.length - 1} OFFSET $${params.length}`,
            params,
        );
        res.json({
            thanhCong: true,
            duLieu: technicians.rows.map((row) => ({
                id: row.id,
                hoTen: row.ho_ten,
                email: row.email,
                sdt: row.sdt,
                soSuCoDangXuLy: row.so_su_co_dang_xu_ly,
            })),
            phanTrang: {
                trang: page,
                gioiHan: limit,
                tongSo: count.rows[0].total,
                tongTrang: Math.ceil(count.rows[0].total / limit),
            },
        });
    } catch (error) {
        next(error);
    }
});

module.exports = router;
