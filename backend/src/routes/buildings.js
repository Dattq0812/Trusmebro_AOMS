const express = require('express');
const { truyVan } = require('../db');
const { xacThuc, choPhep } = require('../middleware/auth');
const { validateBody } = require('../middleware/validate');
const { validateBuildingId, validateBuilding } = require('../validators/building');

const router = express.Router();

const buildingSelect = `
    SELECT t.id, t.ten, t.dia_chi AS "diaChi",
           COUNT(c.id)::int AS "soCanHo",
           COUNT(DISTINCT c.tang)::int AS "soTang"
    FROM toa_nha t
    LEFT JOIN can_ho c ON c.toa_nha_id = t.id
`;

// So trong Node vì LOWER() của database dùng locale C không đổi được chữ có dấu ("Tòa"/"TÒA").
async function nameTaken(name, exceptId) {
    const key = (value) => value.trim().normalize('NFC').toLowerCase();
    const result = await truyVan('SELECT id, ten FROM toa_nha');
    return result.rows.some((row) => row.id !== Number(exceptId) && key(row.ten) === key(name));
}

async function loadBuilding(id) {
    const result = await truyVan(`${buildingSelect} WHERE t.id = $1 GROUP BY t.id`, [id]);
    return result.rows[0];
}

router.use(xacThuc, choPhep('QUAN_LY'));

router.get('/', async (req, res, next) => {
    try {
        const result = await truyVan(`${buildingSelect} GROUP BY t.id ORDER BY t.id`);
        res.json({ thanhCong: true, duLieu: result.rows });
    } catch (error) {
        next(error);
    }
});

router.post('/', validateBody(validateBuilding), async (req, res, next) => {
    try {
        const name = req.body.ten.trim();
        if (await nameTaken(name)) {
            return res.status(409).json({ thanhCong: false, loi: 'Tên tòa nhà đã tồn tại' });
        }
        const created = await truyVan(
            'INSERT INTO toa_nha (ten, dia_chi) VALUES ($1, $2) RETURNING id',
            [name, req.body.diaChi.trim()],
        );
        res.status(201).json({ thanhCong: true, duLieu: await loadBuilding(created.rows[0].id) });
    } catch (error) {
        next(error);
    }
});

router.patch('/:id', validateBuildingId, validateBody(validateBuilding), async (req, res, next) => {
    try {
        const name = req.body.ten.trim();
        if (await nameTaken(name, req.params.id)) {
            return res.status(409).json({ thanhCong: false, loi: 'Tên tòa nhà đã tồn tại' });
        }
        const updated = await truyVan(
            'UPDATE toa_nha SET ten = $1, dia_chi = $2 WHERE id = $3 RETURNING id',
            [name, req.body.diaChi.trim(), req.params.id],
        );
        if (updated.rows.length === 0) {
            return res.status(404).json({ thanhCong: false, loi: 'Không tìm thấy tòa nhà' });
        }
        res.json({ thanhCong: true, duLieu: await loadBuilding(req.params.id) });
    } catch (error) {
        next(error);
    }
});

module.exports = router;
