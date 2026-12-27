const { validateId } = require('./apartment');

const LIMITS = { ten: 100, diaChi: 255 };

function validateBuildingId(req, res, next) {
    if (!validateId(req.params.id)) {
        return res.status(400).json({ thanhCong: false, loi: 'ID tòa nhà không hợp lệ' });
    }
    next();
}

function validateBuilding(body) {
    return Object.entries(LIMITS)
        .filter(([field, maximum]) => typeof body[field] !== 'string'
            || body[field].trim().length === 0 || body[field].trim().length > maximum)
        .map(([field, maximum]) => ({ truong: field, loi: `Bắt buộc, tối đa ${maximum} ký tự` }));
}

module.exports = { validateBuildingId, validateBuilding };
