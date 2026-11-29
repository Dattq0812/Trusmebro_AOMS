package vn.trusmebro.aoms.admin.model;

import java.math.BigDecimal;

/** GET /api/hoa-don and GET /api/cong-no rows. */
public class HoaDon {
    public int id;
    public int canHoId;
    public String maCanHo;
    public int toaNhaId;
    public String tenToaNha;
    /** yyyy-MM */
    public String thang;
    public BigDecimal tongTien;
    public String hanNop;
    /** CHUA_THANH_TOAN, CHO_DUYET, DA_THANH_TOAN; cong-no also reports QUA_HAN. */
    public String trangThai;
}
