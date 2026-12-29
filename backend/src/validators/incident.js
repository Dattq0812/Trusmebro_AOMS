const INCIDENT_STATUSES = ['MOI', 'DA_TIEP_NHAN', 'DANG_XU_LY', 'DA_HOAN_TAT', 'DA_DONG'];

const INCIDENT_LOCATIONS = ['CAN_HO', 'HANH_LANG', 'HAM_XE', 'KHAC'];

function isPositiveInteger(value) {
    return Number.isInteger(value) && value > 0;
}

function validateCreateIncident(body) {
    const errors = [];
    if (!isPositiveInteger(body.canHoId)) {
        errors.push({ truong: 'canHoId', loi: 'ID căn hộ không hợp lệ' });
    }
    if (typeof body.tieuDe !== 'string' || body.tieuDe.trim().length === 0 || body.tieuDe.length > 150) {
        errors.push({ truong: 'tieuDe', loi: 'Tiêu đề không hợp lệ' });
    }
    if (typeof body.moTa !== 'string' || body.moTa.trim().length === 0 || body.moTa.length > 5000) {
        errors.push({ truong: 'moTa', loi: 'Mô tả không hợp lệ' });
    }
    if (body.danhMuc !== undefined && body.danhMuc !== null && (
        typeof body.danhMuc !== 'string' || body.danhMuc.trim().length === 0 || body.danhMuc.length > 50
    )) {
        errors.push({ truong: 'danhMuc', loi: 'Danh mục không hợp lệ' });
    }
    if (body.viTri !== undefined && !INCIDENT_LOCATIONS.includes(body.viTri)) {
        errors.push({ truong: 'viTri', loi: 'Vị trí phải là CAN_HO, HANH_LANG, HAM_XE hoặc KHAC' });
    }
    return errors;
}

function validateAssignment(body) {
    if (!isPositiveInteger(body.nhanVienId)) {
        return [{ truong: 'nhanVienId', loi: 'ID nhân viên kỹ thuật không hợp lệ' }];
    }
    return [];
}

function validateIncidentStatus(body) {
    const errors = [];
    if (!['DANG_XU_LY', 'DA_HOAN_TAT'].includes(body.trangThai)) {
        errors.push({ truong: 'trangThai', loi: 'Trạng thái cập nhật không hợp lệ' });
    }
    if (body.ghiChu !== undefined && body.ghiChu !== null && (
        typeof body.ghiChu !== 'string' || body.ghiChu.length > 1000
    )) {
        errors.push({ truong: 'ghiChu', loi: 'Ghi chú không hợp lệ' });
    }
    return errors;
}

function validateRating(body) {
    const errors = [];
    if (!Number.isInteger(body.diem) || body.diem < 1 || body.diem > 5) {
        errors.push({ truong: 'diem', loi: 'Điểm đánh giá phải là số nguyên từ 1 đến 5' });
    }
    if (body.nhanXet !== undefined && body.nhanXet !== null && (
        typeof body.nhanXet !== 'string' || body.nhanXet.length > 1000
    )) {
        errors.push({ truong: 'nhanXet', loi: 'Nhận xét không hợp lệ' });
    }
    return errors;
}

function validateIncidentId(req, res, next) {
    if (!/^\d+$/.test(req.params.id) || !isPositiveInteger(Number(req.params.id))) {
        return res.status(400).json({ thanhCong: false, loi: 'ID sự cố không hợp lệ' });
    }
    next();
}

module.exports = {
    INCIDENT_STATUSES,
    validateCreateIncident,
    validateAssignment,
    validateIncidentStatus,
    validateRating,
    validateIncidentId,
};
