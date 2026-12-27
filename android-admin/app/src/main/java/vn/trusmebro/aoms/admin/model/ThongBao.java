package vn.trusmebro.aoms.admin.model;

/** GET/POST /api/thong-bao (backend Phase 6). */
public class ThongBao {
    public static final String TOAN_KHU = "TOAN_KHU";
    public static final String TOA_NHA = "TOA_NHA";
    public static final String CAN_HO = "CAN_HO";

    public int id;
    public String tieuDe;
    public String noiDung;
    public String phamVi;
    public Integer toaNhaId;
    public Integer canHoId;
    public String taoLuc;
    public int soNguoiNhan;
    /** Set only on a draft saved on this phone (NhapStore); null for a notification that was sent. */
    public String maNhap;
}
