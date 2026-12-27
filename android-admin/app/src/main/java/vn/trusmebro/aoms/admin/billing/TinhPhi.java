package vn.trusmebro.aoms.admin.billing;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.Calendar;
import java.util.GregorianCalendar;
import java.util.List;

import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.KhoanPhi;

/**
 * Invoice preview math, kept identical to POST /api/hoa-don/phat-hanh (backend src/routes/billing.js):
 * quantity = area for THEO_M2, otherwise 1, times the weeks of the month for a TUAN fee; each line = ROUND(quantity * price, 2); total = sum of lines;
 * only the fees of the apartment's own building apply.
 */
public final class TinhPhi {
    private TinhPhi() {
    }

    /** Weeks charged in {@code thang} (yyyy-MM): its Mondays, so a week spanning two months counts once. */
    public static int soTuan(String thang) {
        Calendar ngay = new GregorianCalendar(Integer.parseInt(thang.substring(0, 4)),
                Integer.parseInt(thang.substring(5, 7)) - 1, 1);
        int thuHaiDau = 1 + (Calendar.MONDAY - ngay.get(Calendar.DAY_OF_WEEK) + 7) % 7;
        return (ngay.getActualMaximum(Calendar.DAY_OF_MONTH) - thuHaiDau) / 7 + 1;
    }

    public static BigDecimal thanhTien(KhoanPhi phi, BigDecimal dienTich, String thang) {
        BigDecimal soLuong = KhoanPhi.THEO_M2.equals(phi.cachTinh) ? dienTich : BigDecimal.ONE;
        if (KhoanPhi.TUAN.equals(phi.chuKy)) {
            soLuong = soLuong.multiply(BigDecimal.valueOf(soTuan(thang)));
        }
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

    public static BigDecimal tongTien(List<KhoanPhi> khoanPhi, CanHo canHo, String thang) {
        BigDecimal tong = BigDecimal.ZERO;
        for (KhoanPhi phi : khoanPhi) {
            if (phi.toaNhaId == canHo.toaNhaId) {
                tong = tong.add(thanhTien(phi, canHo.dienTich, thang));
            }
        }
        return tong;
    }
}
