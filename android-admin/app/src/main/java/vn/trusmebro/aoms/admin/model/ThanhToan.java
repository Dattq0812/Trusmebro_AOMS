package vn.trusmebro.aoms.admin.model;

import java.math.BigDecimal;

/** GET /api/thanh-toan rows: a resident's payment claim waiting for the manager. */
public class ThanhToan {
    public int id;
    public int hoaDonId;
    public int nguoiDungId;
    public String maGiaoDich;
    public BigDecimal soTien;
    public String phuongThuc;
    /** CHO_DUYET, DA_DUYET, TU_CHOI, THAT_BAI */
    public String trangThai;
    public String ghiChu;
    /** When the money was accepted; null until then. */
    public String duyetLuc;
    public String taoLuc;
}
