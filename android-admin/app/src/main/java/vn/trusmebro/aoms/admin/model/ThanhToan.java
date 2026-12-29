package vn.trusmebro.aoms.admin.model;

import java.math.BigDecimal;

/** GET /api/thanh-toan rows: a resident's payment claim waiting for the manager. */
public class ThanhToan {
    public int id;
    public int hoaDonId;
    public int nguoiDungId;
    public String maGiaoDich;
    public BigDecimal soTien;
    /** CHUYEN_KHOAN or TIEN_MAT; free text on payments made before the backend fixed the list. */
    public String phuongThuc;
    /** CHO_DUYET, CHO_XAC_NHAN (cash to be confirmed), DA_DUYET, TU_CHOI, THAT_BAI */
    public String trangThai;
    public String ghiChu;
    /** Path of the transfer receipt photo, or null. */
    public String anhBienLai;
    /** When the money was accepted; null until then. */
    public String duyetLuc;
    public String taoLuc;
    public boolean thanhToanGiaLap;

    /** Only cash payments need the manager to approve or reject them. */
    public boolean choXuLy() {
        return "TIEN_MAT".equals(phuongThuc)
                && ("CHO_DUYET".equals(trangThai) || "CHO_XAC_NHAN".equals(trangThai));
    }
}
