package vn.trusmebro.aoms.admin.billing;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.List;

import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.KhoanPhi;

/**
 * Invoice preview math, kept identical to POST /api/hoa-don/phat-hanh (backend src/routes/billing.js):
 * quantity = area for THEO_M2, otherwise 1; each line = ROUND(quantity * price, 2); total = sum of lines;
 * only the fees of the apartment's own building apply.
 */
public final class TinhPhi {
    private TinhPhi() {
    }

    public static BigDecimal thanhTien(KhoanPhi phi, BigDecimal dienTich) {
        BigDecimal soLuong = KhoanPhi.THEO_M2.equals(phi.cachTinh) ? dienTich : BigDecimal.ONE;
        return soLuong.multiply(phi.donGia).setScale(2, RoundingMode.HALF_UP);
    }

    /** Fees that the backend will apply to this apartment; empty means it will be skipped. */
    public static boolean coKhoanPhi(List<KhoanPhi> khoanPhi, CanHo canHo) {
        for (KhoanPhi phi : khoanPhi) {
            if (phi.toaNhaId == canHo.toaNhaId) {
                return true;
            }
        }
        return false;
    }

    public static BigDecimal tongTien(List<KhoanPhi> khoanPhi, CanHo canHo) {
        BigDecimal tong = BigDecimal.ZERO;
        for (KhoanPhi phi : khoanPhi) {
            if (phi.toaNhaId == canHo.toaNhaId) {
                tong = tong.add(thanhTien(phi, canHo.dienTich));
            }
        }
        return tong;
    }
}
