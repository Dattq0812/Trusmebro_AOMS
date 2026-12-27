package vn.trusmebro.aoms.admin.billing;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.GregorianCalendar;
import java.util.List;
import java.util.Map;

import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.KhoanPhi;

/**
 * Invoice preview math, kept identical to POST /api/hoa-don/phat-hanh (backend src/routes/billing.js):
 * quantity = area for THEO_M2, the entered quantity for THEO_SO_LUONG, otherwise 1, times the weeks of the month for a TUAN fee; each line = ROUND(quantity * price, 2); total = sum of lines;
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

    /**
     * nhap: fee id to (apartment id to quantity) of the THEO_SO_LUONG fees. A fee missing from it comes from
     * a server that cannot store quantities and charges 1; an apartment missing or 0 is not charged.
     */
    private static BigDecimal soLuong(KhoanPhi phi, CanHo canHo, Map<Integer, Map<Integer, BigDecimal>> nhap) {
        if (KhoanPhi.THEO_M2.equals(phi.cachTinh)) {
            return canHo.dienTich;
        }
        Map<Integer, BigDecimal> cuaPhi = KhoanPhi.THEO_SO_LUONG.equals(phi.cachTinh) ? nhap.get(phi.id) : null;
        if (cuaPhi == null) {
            return BigDecimal.ONE;
        }
        BigDecimal soLuong = cuaPhi.get(canHo.id);
        return soLuong == null ? BigDecimal.ZERO : soLuong;
    }

    public static BigDecimal thanhTien(KhoanPhi phi, BigDecimal soLuong, String thang) {
        if (KhoanPhi.TUAN.equals(phi.chuKy)) {
            soLuong = soLuong.multiply(BigDecimal.valueOf(soTuan(thang)));
        }
        return soLuong.multiply(phi.donGia).setScale(2, RoundingMode.HALF_UP);
    }

    /** Fees that the backend will apply to this apartment; empty means it will be skipped. */
    public static boolean coKhoanPhi(List<KhoanPhi> khoanPhi, CanHo canHo, Map<Integer, Map<Integer, BigDecimal>> nhap) {
        for (KhoanPhi phi : khoanPhi) {
            if (phi.toaNhaId == canHo.toaNhaId && soLuong(phi, canHo, nhap).signum() > 0) {
                return true;
            }
        }
        return false;
    }

    /** Names of the fees left off this apartment's invoice because no quantity was ever entered. */
    public static List<String> chuaNhap(List<KhoanPhi> khoanPhi, CanHo canHo, Map<Integer, Map<Integer, BigDecimal>> nhap) {
        List<String> ten = new ArrayList<>();
        for (KhoanPhi phi : khoanPhi) {
            Map<Integer, BigDecimal> cuaPhi = nhap.get(phi.id);
            if (phi.toaNhaId == canHo.toaNhaId && cuaPhi != null && cuaPhi.get(canHo.id) == null) {
                ten.add(phi.ten);
            }
        }
        return ten;
    }

    public static BigDecimal tongTien(List<KhoanPhi> khoanPhi, CanHo canHo, Map<Integer, Map<Integer, BigDecimal>> nhap, String thang) {
        BigDecimal tong = BigDecimal.ZERO;
        for (KhoanPhi phi : khoanPhi) {
            if (phi.toaNhaId == canHo.toaNhaId) {
                tong = tong.add(thanhTien(phi, soLuong(phi, canHo, nhap), thang));
            }
        }
        return tong;
    }
}
