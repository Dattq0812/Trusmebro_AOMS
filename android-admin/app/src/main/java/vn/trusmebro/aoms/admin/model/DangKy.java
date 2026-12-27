package vn.trusmebro.aoms.admin.model;

/**
 * One row of GET /api/thang-may/dang-ky, /api/dang-ky-dich-vu or /api/khach-tham.
 * The three lists share id, apartment and status, so one class holds the union of their fields.
 */
public class DangKy {
    public int id;
    public String maCanHo;
    /** CHO_DUYET, DA_DUYET, TU_CHOI; for a visitor DA_DANG_KY, DA_VAO, DA_RA (null from an older server). */
    public String trangThai;
    public String taoLuc;
    public String ghiChu;

    // Elevator booking
    public String ngayChuyen;
    public String gioBatDau;
    public String gioKetThuc;

    // Service registration
    public String tenDichVu;
    public String moTa;

    // Visitor
    public String tenKhach;
    public String giayTo;
    public String batDau;
    public String ketThuc;
}
