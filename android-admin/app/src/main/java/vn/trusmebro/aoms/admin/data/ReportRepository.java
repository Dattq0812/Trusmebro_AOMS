package vn.trusmebro.aoms.admin.data;

import android.content.Context;

import java.math.BigDecimal;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.List;
import java.util.Locale;
import java.util.Map;

import vn.trusmebro.aoms.admin.billing.BaoCao;
import vn.trusmebro.aoms.admin.model.BaoCaoDong;
import vn.trusmebro.aoms.admin.model.SuCo;
import vn.trusmebro.aoms.admin.model.TienIch;

/** Reports (backend Phase 6: GET /api/bao-cao/doanh-thu, /cong-no, /su-co, /dich-vu; plus GET /api/tien-ich). */
public final class ReportRepository {
    /** Revenue is grouped by invoice month: money collected for that month's invoices. */
    public static final class DuLieu {
        public final String thangNay;
        public final Map<String, BigDecimal> doanhThu6Thang;
        public final BigDecimal daThu;
        public final BigDecimal conNo;
        public final Map<String, Integer> suCo;
        /** Kind → {total, pending}; see BaoCao.dichVuTheoLoai. */
        public final Map<String, int[]> dichVu;
        /** Facility name → places booked in its upcoming slots, most booked first (top 5). */
        public final Map<String, Integer> tienIch;
        public final BaoCao.ThoiGianXuLy thoiGianXuLy;

        DuLieu(String thangNay, Map<String, BigDecimal> doanhThu6Thang, BigDecimal conNo, Map<String, Integer> suCo,
               Map<String, int[]> dichVu, Map<String, Integer> tienIch, BaoCao.ThoiGianXuLy thoiGianXuLy) {
            this.thoiGianXuLy = thoiGianXuLy;
            this.thangNay = thangNay;
            this.doanhThu6Thang = doanhThu6Thang;
            this.daThu = doanhThu6Thang.get(thangNay);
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

    public DuLieu tai() throws Exception {
        String thangNay = new SimpleDateFormat("yyyy-MM", Locale.US).format(new Date());
        List<BaoCaoDong> doanhThu = ApiClient.goi(context, api.baoCao("doanh-thu", null)).duLieu;
        List<BaoCaoDong> congNo = ApiClient.goi(context, api.baoCao("cong-no", thangNay)).duLieu;
        List<BaoCaoDong> suCo = ApiClient.goi(context, api.baoCao("su-co", null)).duLieu;
        List<BaoCaoDong> dichVu = ApiClient.goi(context, api.baoCao("dich-vu", null)).duLieu;
        // ponytail: no /bao-cao for facilities yet, so this counts bookings of upcoming slots only
        // (GET /api/tien-ich returns slots after now). Switch to a backend report once one exists.
        List<TienIch> tienIch = ApiClient.goi(context, api.tienIch()).duLieu;
        return new DuLieu(thangNay,
                BaoCao.theoThang(doanhThu, thangNay, 6, true),
                BaoCao.theoThang(congNo, thangNay, 1, false).get(thangNay),
                BaoCao.suCoTheoTrangThai(suCo, SuCo.TRANG_THAI),
                BaoCao.dichVuTheoLoai(dichVu),
                BaoCao.tienIchTheoLuotDat(tienIch, 5),
                // GET /api/su-co (all incidents for QUAN_LY) carries taoLuc and hoanTatLuc.
                BaoCao.thoiGianXuLyTrungBinh(ApiClient.goi(context, api.suCo(null)).duLieu));
    }
}
