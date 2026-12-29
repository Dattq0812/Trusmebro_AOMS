package vn.trusmebro.aoms.admin.model;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;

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
    /** CHUA_THANH_TOAN, CHO_DUYET, CHO_XAC_NHAN, DA_THANH_TOAN, QUA_HAN. */
    public String trangThai;
    /** Fee lines; only filled by GET /api/hoa-don/:id. */
    public List<ChiTiet> chiTiet = new ArrayList<>();

    public static class ChiTiet {
        public int id;
        /** PHI_PHAT_SINH for a fee added to this invoice only; other lines cannot be removed. */
        public String loaiDong;
        public String tenKhoan;
        /** Area in m² for THEO_M2 fees, otherwise 1. */
        public BigDecimal soLuong;
        public BigDecimal donGia;
        public BigDecimal thanhTien;
    }

    /** GET /api/hoa-don/:id/bien-lai: issued when the manager approves a payment. */
    public static class BienLai {
        public String soBienLai;
        public BigDecimal soTien;
        public String phatHanhLuc;
        public boolean thanhToanGiaLap;
    }
}
