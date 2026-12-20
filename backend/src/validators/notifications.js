function isPositiveInteger(value) {
    return Number.isInteger(value) && value > 0;
}

function validateNotification(body) {
    const errors = [];
    if (typeof body.tieuDe !== 'string' || !body.tieuDe.trim() || body.tieuDe.length > 150) {
        errors.push({ truong: 'tieuDe', loi: 'Tiêu đề không hợp lệ' });
    }
    if (typeof body.noiDung !== 'string' || !body.noiDung.trim() || body.noiDung.length > 10000) {
        errors.push({ truong: 'noiDung', loi: 'Nội dung không hợp lệ' });
    }
    if (!['TOAN_KHU', 'TOA_NHA', 'CAN_HO'].includes(body.phamVi)) {
        errors.push({ truong: 'phamVi', loi: 'Phạm vi thông báo không hợp lệ' });
    }
    if (body.phamVi === 'TOA_NHA' && !isPositiveInteger(body.toaNhaId)) {
        errors.push({ truong: 'toaNhaId', loi: 'ID tòa nhà không hợp lệ' });
    }
    if (body.phamVi === 'CAN_HO' && !isPositiveInteger(body.canHoId)) {
        errors.push({ truong: 'canHoId', loi: 'ID căn hộ không hợp lệ' });
    }
    if (body.toaNhaId !== undefined && body.phamVi !== 'TOA_NHA') {
        errors.push({ truong: 'toaNhaId', loi: 'Không dùng toaNhaId với phạm vi này' });
    }
    if (body.canHoId !== undefined && body.phamVi !== 'CAN_HO') {
        errors.push({ truong: 'canHoId', loi: 'Không dùng canHoId với phạm vi này' });
    }
    return errors;
}

function validateReportFilters(query) {
    const errors = [];
    if (query.thang !== undefined && !/^\d{4}-(0[1-9]|1[0-2])$/.test(query.thang)) {
        errors.push({ truong: 'thang', loi: 'Tháng phải có định dạng YYYY-MM' });
    }
    if (query.toaNhaId !== undefined
        && (!/^\d+$/.test(query.toaNhaId) || Number(query.toaNhaId) < 1)) {
        errors.push({ truong: 'toaNhaId', loi: 'ID tòa nhà không hợp lệ' });
    }
    return errors;
}

function validateNotificationId(req, res, next) {
    if (!/^\d+$/.test(req.params.id) || Number(req.params.id) < 1) {
        return res.status(400).json({ thanhCong: false, loi: 'ID thông báo không hợp lệ' });
    }
    next();
}

module.exports = { validateNotification, validateReportFilters, validateNotificationId };
