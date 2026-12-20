package vn.trusmebro.aoms.admin.model;

import java.math.BigDecimal;

/** Mirrors table khoan_phi: each fee belongs to one building; cachTinh is THEO_M2, CO_DINH or THEO_SO_LUONG. */
public class KhoanPhi {
    public static final String THEO_M2 = "THEO_M2";
    public static final String CO_DINH = "CO_DINH";
    public static final String THEO_SO_LUONG = "THEO_SO_LUONG";
    public static final String[] CACH_TINH = {THEO_M2, CO_DINH, THEO_SO_LUONG};

    public int id;
    public int toaNhaId;
    public String tenToaNha;
    public String ten;
    public String cachTinh;
    public BigDecimal donGia;

    public KhoanPhi() {
    }

    public KhoanPhi(int id, int toaNhaId, String tenToaNha, String ten, String cachTinh, BigDecimal donGia) {
        this.id = id;
        this.toaNhaId = toaNhaId;
        this.tenToaNha = tenToaNha;
        this.ten = ten;
        this.cachTinh = cachTinh;
        this.donGia = donGia;
    }

    public static String nhanCachTinh(String cachTinh) {
        switch (cachTinh) {
            case THEO_M2:
                return "Theo m²";
            case CO_DINH:
                return "Cố định mỗi căn";
            default:
                return "Theo số lượng";
        }
    }

    /** Unit suffix shown after the price. */
    public String donVi() {
        return THEO_M2.equals(cachTinh) ? "/m²" : THEO_SO_LUONG.equals(cachTinh) ? "/đơn vị" : "/căn";
    }
}
