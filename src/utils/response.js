function mapNguoiDung(row) {
    return {
        id: row.id,
        email: row.email,
        hoTen: row.ho_ten,
        sdt: row.sdt,
        vaiTro: row.vai_tro,
    };
}

function mapCanHo(row) {
    return {
        id: row.id,
        toaNhaId: row.toa_nha_id,
        tenToaNha: row.ten_toa_nha,
        diaChiToaNha: row.dia_chi_toa_nha,
        maCanHo: row.ma_can_ho,
        dienTich: row.dien_tich,
        tang: row.tang,
        soPhongNgu: row.so_phong_ngu,
        soPhongTam: row.so_phong_tam,
        huong: row.huong,
        trangThaiCanHo: row.trang_thai_can_ho,
        ghiChuBanGiao: row.ghi_chu_ban_giao,
        maDongHoDien: row.ma_dong_ho_dien,
        maDongHoNuoc: row.ma_dong_ho_nuoc,
        cuDan: row.cu_dan || [],
    };
}

module.exports = { mapNguoiDung, mapCanHo };
