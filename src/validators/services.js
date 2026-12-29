function isPositiveInteger(value) {
    return Number.isInteger(value) && value > 0;
}

function isValidDate(value) {
    if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) {
        return false;
    }
    const date = new Date(`${value}T00:00:00.000Z`);
    return !Number.isNaN(date.getTime()) && date.toISOString().slice(0, 10) === value;
}

function isValidTime(value) {
    return typeof value === 'string' && /^([01]\d|2[0-3]):[0-5]\d(:[0-5]\d)?$/.test(value);
}

function isValidTimestamp(value) {
    return typeof value === 'string'
        && /^\d{4}-\d{2}-\d{2}T.*(?:Z|[+-]\d{2}:\d{2})$/.test(value)
        && isValidDate(value.slice(0, 10))
        && !Number.isNaN(Date.parse(value));
}

function timeToSeconds(value) {
    const [hours, minutes, seconds = '0'] = value.split(':');
    return Number(hours) * 3600 + Number(minutes) * 60 + Number(seconds);
}

function validateFacility(body) {
    const errors = [];
    if (!isPositiveInteger(body.toaNhaId)) {
        errors.push({ truong: 'toaNhaId', loi: 'ID tòa nhà không hợp lệ' });
    }
    if (typeof body.ten !== 'string' || !body.ten.trim() || body.ten.length > 100) {
        errors.push({ truong: 'ten', loi: 'Tên tiện ích không hợp lệ' });
    }
    if (!Number.isInteger(body.sucChua) || body.sucChua < 1) {
        errors.push({ truong: 'sucChua', loi: 'Sức chứa phải là số nguyên dương' });
    }
    if (body.moTa !== undefined && body.moTa !== null && typeof body.moTa !== 'string') {
        errors.push({ truong: 'moTa', loi: 'Mô tả không hợp lệ' });
    }
    return errors;
}

function validateFacilityUpdate(body) {
    const errors = [];
    const fields = ['ten', 'moTa', 'sucChua', 'dangHoatDong'];
    if (!fields.some((field) => body[field] !== undefined)) {
        errors.push({ truong: 'body', loi: 'Phải có ít nhất một trường cần cập nhật' });
    }
    // Tiện ích không chuyển sang tòa khác; các trường còn lại dùng chung luật với lúc tạo.
    const checked = validateFacility({ toaNhaId: 1, ten: 'x', sucChua: 1, ...body });
    if (body.toaNhaId !== undefined) {
        errors.push({ truong: 'toaNhaId', loi: 'Không thể chuyển tiện ích sang tòa nhà khác' });
    }
    if (body.dangHoatDong !== undefined && typeof body.dangHoatDong !== 'boolean') {
        errors.push({ truong: 'dangHoatDong', loi: 'Trạng thái hoạt động không hợp lệ' });
    }
    return [...errors, ...checked];
}

function validateVisitorStatus(body) {
    return ['DA_VAO', 'DA_RA'].includes(body.trangThai)
        ? []
        : [{ truong: 'trangThai', loi: 'Trạng thái phải là DA_VAO hoặc DA_RA' }];
}

function validateFacilitySlot(body) {
    const errors = [];
    if (!isValidTimestamp(body.batDau)) {
        errors.push({ truong: 'batDau', loi: 'Thời gian bắt đầu phải là ISO 8601 kèm múi giờ' });
    }
    if (!isValidTimestamp(body.ketThuc)) {
        errors.push({ truong: 'ketThuc', loi: 'Thời gian kết thúc phải là ISO 8601 kèm múi giờ' });
    }
    if (isValidTimestamp(body.batDau) && isValidTimestamp(body.ketThuc)
        && Date.parse(body.ketThuc) <= Date.parse(body.batDau)) {
        errors.push({ truong: 'ketThuc', loi: 'Thời gian kết thúc phải sau thời gian bắt đầu' });
    }
    if (!Number.isInteger(body.sucChua) || body.sucChua < 1) {
        errors.push({ truong: 'sucChua', loi: 'Sức chứa phải là số nguyên dương' });
    }
    if (body.gioiHanMoiNguoi !== undefined && body.gioiHanMoiNguoi !== null
        && (!Number.isInteger(body.gioiHanMoiNguoi) || body.gioiHanMoiNguoi < 1
            || (Number.isInteger(body.sucChua) && body.gioiHanMoiNguoi > body.sucChua))) {
        errors.push({ truong: 'gioiHanMoiNguoi', loi: 'Giới hạn mỗi cư dân phải từ 1 đến sức chứa khung giờ' });
    }
    return errors;
}

function validateFacilityBooking(body) {
    const errors = [];
    if (!isPositiveInteger(body.khungGioId)) {
        errors.push({ truong: 'khungGioId', loi: 'ID khung giờ không hợp lệ' });
    }
    if (body.soLuong !== undefined && (!Number.isInteger(body.soLuong) || body.soLuong < 1)) {
        errors.push({ truong: 'soLuong', loi: 'Số lượng phải là số nguyên dương' });
    }
    if (body.canHoId !== undefined && !isPositiveInteger(body.canHoId)) {
        errors.push({ truong: 'canHoId', loi: 'ID căn hộ không hợp lệ' });
    }
    return errors;
}

function validateCatalogService(body) {
    const errors = [];
    if (!isPositiveInteger(body.toaNhaId)) {
        errors.push({ truong: 'toaNhaId', loi: 'ID tòa nhà không hợp lệ' });
    }
    if (typeof body.maDichVu !== 'string' || !/^[A-Za-z0-9_-]{2,40}$/.test(body.maDichVu)) {
        errors.push({ truong: 'maDichVu', loi: 'Mã dịch vụ chỉ gồm 2-40 ký tự chữ, số, gạch ngang hoặc gạch dưới' });
    }
    if (typeof body.ten !== 'string' || !body.ten.trim() || body.ten.length > 100) {
        errors.push({ truong: 'ten', loi: 'Tên dịch vụ không hợp lệ' });
    }
    if (body.nhom !== undefined && body.nhom !== null
        && (typeof body.nhom !== 'string' || body.nhom.length > 60)) {
        errors.push({ truong: 'nhom', loi: 'Nhóm dịch vụ không hợp lệ' });
    }
    if (body.moTa !== undefined && body.moTa !== null && typeof body.moTa !== 'string') {
        errors.push({ truong: 'moTa', loi: 'Mô tả dịch vụ không hợp lệ' });
    }
    if (body.donGia !== undefined && (
        typeof body.donGia !== 'number' || !Number.isFinite(body.donGia) || body.donGia < 0
    )) {
        errors.push({ truong: 'donGia', loi: 'Đơn giá phải là số không âm' });
    }
    if (body.thoiLuongPhut !== undefined
        && (!Number.isInteger(body.thoiLuongPhut) || body.thoiLuongPhut < 1)) {
        errors.push({ truong: 'thoiLuongPhut', loi: 'Thời lượng phải là số nguyên dương' });
    }
    if (body.dangHoatDong !== undefined && typeof body.dangHoatDong !== 'boolean') {
        errors.push({ truong: 'dangHoatDong', loi: 'Trạng thái hoạt động không hợp lệ' });
    }
    return errors;
}

function validateCatalogServiceUpdate(body) {
    const errors = [];
    const fields = ['maDichVu', 'ten', 'nhom', 'moTa', 'donGia', 'thoiLuongPhut', 'dangHoatDong'];
    if (!fields.some((field) => Object.prototype.hasOwnProperty.call(body, field))) {
        errors.push({ truong: 'body', loi: 'Phải có ít nhất một trường cần cập nhật' });
    }
    for (const field of Object.keys(body)) {
        if (!fields.includes(field) && field !== 'toaNhaId') {
            errors.push({ truong: field, loi: 'Trường không được phép cập nhật' });
        }
    }
    if (body.toaNhaId !== undefined) {
        errors.push({ truong: 'toaNhaId', loi: 'Không thể chuyển dịch vụ sang tòa nhà khác' });
    }
    if (body.maDichVu !== undefined && (
        typeof body.maDichVu !== 'string' || !/^[A-Za-z0-9_-]{2,40}$/.test(body.maDichVu)
    )) {
        errors.push({ truong: 'maDichVu', loi: 'Mã dịch vụ không hợp lệ' });
    }
    if (body.ten !== undefined && (
        typeof body.ten !== 'string' || !body.ten.trim() || body.ten.length > 100
    )) {
        errors.push({ truong: 'ten', loi: 'Tên dịch vụ không hợp lệ' });
    }
    if (body.nhom !== undefined && body.nhom !== null
        && (typeof body.nhom !== 'string' || body.nhom.length > 60)) {
        errors.push({ truong: 'nhom', loi: 'Nhóm dịch vụ không hợp lệ' });
    }
    if (body.moTa !== undefined && body.moTa !== null && typeof body.moTa !== 'string') {
        errors.push({ truong: 'moTa', loi: 'Mô tả dịch vụ không hợp lệ' });
    }
    if (body.donGia !== undefined && (
        typeof body.donGia !== 'number' || !Number.isFinite(body.donGia) || body.donGia < 0
    )) {
        errors.push({ truong: 'donGia', loi: 'Đơn giá phải là số không âm' });
    }
    if (body.thoiLuongPhut !== undefined
        && (!Number.isInteger(body.thoiLuongPhut) || body.thoiLuongPhut < 1)) {
        errors.push({ truong: 'thoiLuongPhut', loi: 'Thời lượng phải là số nguyên dương' });
    }
    if (body.dangHoatDong !== undefined && typeof body.dangHoatDong !== 'boolean') {
        errors.push({ truong: 'dangHoatDong', loi: 'Trạng thái hoạt động không hợp lệ' });
    }
    return errors;
}

function validateServiceSlot(body) {
    const errors = validateFacilitySlot(body);
    return errors;
}

function validateServiceBooking(body) {
    const errors = [];
    if (!isPositiveInteger(body.khungGioId)) {
        errors.push({ truong: 'khungGioId', loi: 'ID khung giờ không hợp lệ' });
    }
    if (body.canHoId !== undefined && !isPositiveInteger(body.canHoId)) {
        errors.push({ truong: 'canHoId', loi: 'ID căn hộ không hợp lệ' });
    }
    if (body.soLuong !== undefined && (!Number.isInteger(body.soLuong) || body.soLuong < 1)) {
        errors.push({ truong: 'soLuong', loi: 'Số lượng phải là số nguyên dương' });
    }
    return errors;
}

function validateElevatorRegistration(body) {
    const errors = [];
    if (!isPositiveInteger(body.canHoId)) {
        errors.push({ truong: 'canHoId', loi: 'ID căn hộ không hợp lệ' });
    }
    if (!isValidDate(body.ngayChuyen)) {
        errors.push({ truong: 'ngayChuyen', loi: 'Ngày chuyển phải có định dạng YYYY-MM-DD hợp lệ' });
    }
    if (!isValidTime(body.gioBatDau)) {
        errors.push({ truong: 'gioBatDau', loi: 'Giờ bắt đầu không hợp lệ' });
    }
    if (!isValidTime(body.gioKetThuc)) {
        errors.push({ truong: 'gioKetThuc', loi: 'Giờ kết thúc không hợp lệ' });
    }
    if (isValidTime(body.gioBatDau) && isValidTime(body.gioKetThuc)
        && timeToSeconds(body.gioKetThuc) <= timeToSeconds(body.gioBatDau)) {
        errors.push({ truong: 'gioKetThuc', loi: 'Giờ kết thúc phải sau giờ bắt đầu' });
    }
    if (body.ghiChu !== undefined && body.ghiChu !== null
        && (typeof body.ghiChu !== 'string' || body.ghiChu.length > 1000)) {
        errors.push({ truong: 'ghiChu', loi: 'Ghi chú không hợp lệ' });
    }
    return errors;
}

function validateVisitor(body) {
    const errors = [];
    if (!isPositiveInteger(body.canHoId)) {
        errors.push({ truong: 'canHoId', loi: 'ID căn hộ không hợp lệ' });
    }
    if (typeof body.tenKhach !== 'string' || !body.tenKhach.trim() || body.tenKhach.length > 100) {
        errors.push({ truong: 'tenKhach', loi: 'Tên khách không hợp lệ' });
    }
    for (const field of ['batDau', 'ketThuc']) {
        if (!isValidTimestamp(body[field])) {
            errors.push({ truong: field, loi: 'Thời gian phải là ISO 8601 kèm múi giờ' });
        }
    }
    if (isValidTimestamp(body.batDau) && isValidTimestamp(body.ketThuc)
        && Date.parse(body.ketThuc) <= Date.parse(body.batDau)) {
        errors.push({ truong: 'ketThuc', loi: 'Thời gian kết thúc phải sau thời gian bắt đầu' });
    }
    if (body.giayTo !== undefined && body.giayTo !== null
        && (typeof body.giayTo !== 'string' || body.giayTo.length > 50)) {
        errors.push({ truong: 'giayTo', loi: 'Thông tin giấy tờ không hợp lệ' });
    }
    if (body.ghiChu !== undefined && body.ghiChu !== null
        && (typeof body.ghiChu !== 'string' || body.ghiChu.length > 500)) {
        errors.push({ truong: 'ghiChu', loi: 'Ghi chú không hợp lệ' });
    }
    return errors;
}

function validateServiceRegistration(body) {
    const errors = [];
    if (!isPositiveInteger(body.canHoId)) {
        errors.push({ truong: 'canHoId', loi: 'ID căn hộ không hợp lệ' });
    }
    if (typeof body.tenDichVu !== 'string' || !body.tenDichVu.trim() || body.tenDichVu.length > 100) {
        errors.push({ truong: 'tenDichVu', loi: 'Tên dịch vụ không hợp lệ' });
    }
    if (body.moTa !== undefined && body.moTa !== null
        && (typeof body.moTa !== 'string' || body.moTa.length > 3000)) {
        errors.push({ truong: 'moTa', loi: 'Mô tả không hợp lệ' });
    }
    return errors;
}

function validateId(req, res, next) {
    if (!/^\d+$/.test(req.params.id) || !isPositiveInteger(Number(req.params.id))) {
        return res.status(400).json({ thanhCong: false, loi: 'ID không hợp lệ' });
    }
    next();
}

module.exports = {
    validateFacility,
    validateFacilityUpdate,
    validateVisitorStatus,
    validateFacilitySlot,
    validateFacilityBooking,
    validateElevatorRegistration,
    validateVisitor,
    validateServiceRegistration,
    validateCatalogService,
    validateCatalogServiceUpdate,
    validateServiceSlot,
    validateServiceBooking,
    validateId,
};
