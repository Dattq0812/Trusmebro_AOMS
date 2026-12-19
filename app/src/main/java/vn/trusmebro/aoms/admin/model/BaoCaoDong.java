package vn.trusmebro.aoms.admin.model;

import java.math.BigDecimal;

/**
 * One row of GET /api/bao-cao/{doanh-thu, cong-no, su-co}: a month × building group.
 * Each report fills only its own value fields.
 */
public class BaoCaoDong {
    public String thang;
    public int toaNhaId;
    public String tenToaNha;
    // doanh-thu
    public BigDecimal doanhThu;
    // cong-no
    public BigDecimal tongCongNo;
    public int soHoaDonNo;
    // su-co
    public String trangThai;
    public int soLuong;

    public BaoCaoDong() {
    }

    /** Test helper. */
    public BaoCaoDong(String thang, BigDecimal doanhThu, BigDecimal tongCongNo) {
        this.thang = thang;
        this.doanhThu = doanhThu;
        this.tongCongNo = tongCongNo;
    }
}
