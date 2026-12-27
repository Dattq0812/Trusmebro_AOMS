package vn.trusmebro.aoms.admin.data;

import android.content.Context;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import vn.trusmebro.aoms.admin.billing.BaoCao;
import vn.trusmebro.aoms.admin.model.BaoCaoDong;
import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.HoaDon;
import vn.trusmebro.aoms.admin.model.SuCo;
import vn.trusmebro.aoms.admin.model.TienIch;

/** Reports (backend Phase 6: GET /api/bao-cao/doanh-thu, /cong-no, /su-co, /dich-vu; plus GET /api/tien-ich). */
public final class ReportRepository {
    /** Revenue is grouped by invoice month: money collected for that month's invoices. */
    public static final class DuLieu {
        public final String thang;
        public final Map<String, BigDecimal> doanhThu6Thang;
        public final BigDecimal daThu;
        public final BigDecimal conNo;
        public final Map<String, Integer> suCo;
        /** Kind → {total, pending}; see BaoCao.dichVuTheoLoai. */
        public final Map<String, int[]> dichVu;
        /** Facility name → places booked in its upcoming slots, most booked first (top 5). */
        public final Map<String, Integer> tienIch;
        public final BaoCao.ThoiGianXuLy thoiGianXuLy;
        /** How many invoices the month has, and those not paid yet. */
        public int soHoaDon;
        public final List<HoaDon> chuaDong = new ArrayList<>();
        /** Apartment id → names of the people living there now. */
        public final Map<Integer, List<String>> nguoiO = new HashMap<>();

        DuLieu(String thang, Map<String, BigDecimal> doanhThu6Thang, BigDecimal conNo, Map<String, Integer> suCo,
               Map<String, int[]> dichVu, Map<String, Integer> tienIch, BaoCao.ThoiGianXuLy thoiGianXuLy) {
            this.thoiGianXuLy = thoiGianXuLy;
            this.thang = thang;
            this.doanhThu6Thang = doanhThu6Thang;
            this.daThu = doanhThu6Thang.get(thang);
            this.conNo = conNo;
            this.suCo = suCo;
            this.dichVu = dichVu;
            this.tienIch = tienIch;
        }
    }

    private final Context context;
    private final ApiService api;

    public ReportRepository(Context context) {
        this.context = context.getApplicationContext();
        this.api = ApiClient.get(this.context);
    }

    /** The report of one month (yyyy-MM); the revenue chart covers the 6 months ending there. */
    public DuLieu tai(String thang) throws Exception {
        List<BaoCaoDong> doanhThu = ApiClient.goi(context, api.baoCao("doanh-thu", null)).duLieu;
        List<BaoCaoDong> congNo = ApiClient.goi(context, api.baoCao("cong-no", thang)).duLieu;
        List<BaoCaoDong> suCo = ApiClient.goi(context, api.baoCao("su-co", thang)).duLieu;
        List<BaoCaoDong> dichVu = ApiClient.goi(context, api.baoCao("dich-vu", thang)).duLieu;
        // ponytail: no /bao-cao for facilities yet, so this counts bookings of upcoming slots only
        // (GET /api/tien-ich returns slots after now). Switch to a backend report once one exists.
        List<TienIch> tienIch = ApiClient.goi(context, api.tienIch()).duLieu;
        DuLieu duLieu = new DuLieu(thang,
                BaoCao.theoThang(doanhThu, thang, 6, true),
                BaoCao.theoThang(congNo, thang, 1, false).get(thang),
                BaoCao.suCoTheoTrangThai(suCo, SuCo.TRANG_THAI),
                BaoCao.dichVuTheoLoai(dichVu),
                BaoCao.tienIchTheoLuotDat(tienIch, 5),
                // GET /api/su-co (all incidents for QUAN_LY) carries taoLuc and hoanTatLuc.
                BaoCao.thoiGianXuLyTrungBinh(
                        BaoCao.suCoTrongThang(ApiClient.goi(context, api.suCo(null)).duLieu, thang)));
        for (HoaDon hoaDon : ApiClient.goi(context, api.hoaDon(thang)).duLieu) {
            duLieu.soHoaDon++;
            if (!"DA_THANH_TOAN".equals(hoaDon.trangThai)) {
                duLieu.chuaDong.add(hoaDon);
            }
        }
        for (CanHo canHo : ApiClient.goi(context, api.danhSachCanHo()).duLieu) {
            duLieu.nguoiO.put(canHo.id, canHo.hoTen(null));
        }
        return duLieu;
    }
}
