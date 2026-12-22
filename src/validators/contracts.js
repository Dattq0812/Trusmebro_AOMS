function isPositiveInteger(value) {
    return Number.isInteger(value) && value > 0;
}

function isDate(value) {
    if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) {
        return false;
    }
    const date = new Date(`${value}T00:00:00.000Z`);
    return !Number.isNaN(date.getTime()) && date.toISOString().slice(0, 10) === value;
}

function validateContract(body) {
    const errors = [];
    if (!isPositiveInteger(body.canHoId)) {
        errors.push({ truong: 'canHoId', loi: 'ID căn hộ không hợp lệ' });
    }
    if (!isPositiveInteger(body.nguoiThueId)) {
        errors.push({ truong: 'nguoiThueId', loi: 'ID người thuê không hợp lệ' });
    }
    if (!isDate(body.ngayBatDau)) {
        errors.push({ truong: 'ngayBatDau', loi: 'Ngày bắt đầu phải có định dạng YYYY-MM-DD hợp lệ' });
    }
    if (body.ngayKetThuc !== undefined && body.ngayKetThuc !== null && !isDate(body.ngayKetThuc)) {
        errors.push({ truong: 'ngayKetThuc', loi: 'Ngày kết thúc phải có định dạng YYYY-MM-DD hợp lệ' });
    }
    if (isDate(body.ngayBatDau) && isDate(body.ngayKetThuc)
        && body.ngayKetThuc < body.ngayBatDau) {
        errors.push({ truong: 'ngayKetThuc', loi: 'Ngày kết thúc phải từ ngày bắt đầu trở đi' });
    }
    if (typeof body.tienThue !== 'number' || !Number.isFinite(body.tienThue) || body.tienThue <= 0) {
        errors.push({ truong: 'tienThue', loi: 'Tiền thuê phải là số dương' });
    }
    for (const field of ['ngayPhatHanh', 'ngayDenHan']) {
        if (body[field] !== undefined && (!Number.isInteger(body[field]) || body[field] < 1 || body[field] > 28)) {
            errors.push({ truong: field, loi: 'Ngày phải là số nguyên từ 1 đến 28' });
        }
    }
    return errors;
}

function validateContractUpdate(body) {
    const errors = [];
    const fields = ['ngayBatDau', 'ngayKetThuc', 'tienThue', 'ngayPhatHanh', 'ngayDenHan'];
    if (!fields.some((field) => Object.prototype.hasOwnProperty.call(body, field))) {
        errors.push({ truong: 'body', loi: 'Phải có ít nhất một trường cần cập nhật' });
    }
    for (const field of Object.keys(body)) {
        if (!fields.includes(field)) {
            errors.push({ truong: field, loi: 'Trường không được phép cập nhật' });
        }
    }
    if (body.ngayBatDau !== undefined && !isDate(body.ngayBatDau)) {
        errors.push({ truong: 'ngayBatDau', loi: 'Ngày bắt đầu phải có định dạng YYYY-MM-DD hợp lệ' });
    }
    if (body.ngayKetThuc !== undefined && body.ngayKetThuc !== null && !isDate(body.ngayKetThuc)) {
        errors.push({ truong: 'ngayKetThuc', loi: 'Ngày kết thúc phải có định dạng YYYY-MM-DD hợp lệ' });
    }
    if (body.tienThue !== undefined && (
        typeof body.tienThue !== 'number' || !Number.isFinite(body.tienThue) || body.tienThue <= 0
    )) {
        errors.push({ truong: 'tienThue', loi: 'Tiền thuê phải là số dương' });
    }
    for (const field of ['ngayPhatHanh', 'ngayDenHan']) {
        if (body[field] !== undefined && (!Number.isInteger(body[field]) || body[field] < 1 || body[field] > 28)) {
            errors.push({ truong: field, loi: 'Ngày phải là số nguyên từ 1 đến 28' });
        }
    }
    if (body.ngayBatDau && body.ngayKetThuc && body.ngayKetThuc < body.ngayBatDau) {
        errors.push({ truong: 'ngayKetThuc', loi: 'Ngày kết thúc phải từ ngày bắt đầu trở đi' });
    }
    return errors;
}

function validateTermination(body) {
    const errors = [];
    if (!isDate(body.ngayChamDut)) {
        errors.push({ truong: 'ngayChamDut', loi: 'Ngày chấm dứt phải có định dạng YYYY-MM-DD hợp lệ' });
    }
    if (body.lyDo !== undefined && (
        typeof body.lyDo !== 'string' || body.lyDo.trim().length === 0 || body.lyDo.length > 1000
    )) {
        errors.push({ truong: 'lyDo', loi: 'Lý do không hợp lệ' });
    }
    return errors;
}

module.exports = { validateContract, validateContractUpdate, validateTermination };
