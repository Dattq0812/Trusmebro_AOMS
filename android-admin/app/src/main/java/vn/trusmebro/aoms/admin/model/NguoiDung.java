package vn.trusmebro.aoms.admin.model;

public class NguoiDung {
    public int id;
    public String email;
    public String hoTen;
    public String sdt;
    /** QUAN_LY, KY_THUAT or CU_DAN */
    public String vaiTro;
    /** Open incidents of a technician; only GET /api/nhan-vien/ky-thuat sends it. */
    public Integer soSuCoDangXuLy;
}
