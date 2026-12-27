package vn.trusmebro.aoms.admin.billing;

import java.math.BigDecimal;
import java.text.ParseException;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.TimeZone;

import vn.trusmebro.aoms.admin.model.BaoCaoDong;
import vn.trusmebro.aoms.admin.model.SuCo;
import vn.trusmebro.aoms.admin.model.TienIch;

/** Folds the backend's month × building report rows into what the charts show. */
public final class BaoCao {
    private BaoCao() {
    }

    /**
     * The {@code soThang} months ending at {@code thangCuoi} (yyyy-MM), oldest first, each the sum over
     * all buildings of revenue ({@code doanhThu = true}) or outstanding debt. Months with no rows are 0.
     */
    public static Map<String, BigDecimal> theoThang(List<BaoCaoDong> rows, String thangCuoi, int soThang, boolean doanhThu) {
        int nam = Integer.parseInt(thangCuoi.substring(0, 4));
        int thang = Integer.parseInt(thangCuoi.substring(5, 7));
        int dau = nam * 12 + (thang - 1) - (soThang - 1);
        Map<String, BigDecimal> result = new LinkedHashMap<>();
        for (int i = dau; i < dau + soThang; i++) {
            result.put(String.format(java.util.Locale.US, "%04d-%02d", i / 12, i % 12 + 1), BigDecimal.ZERO);
        }
        for (BaoCaoDong row : rows) {
            BigDecimal value = doanhThu ? row.doanhThu : row.tongCongNo;
            if (value != null && result.containsKey(row.thang)) {
                result.put(row.thang, result.get(row.thang).add(value));
            }
        }
        return result;
    }

    /** Registration kinds of GET /api/bao-cao/dich-vu, in display order. */
    public static final String[] LOAI_DICH_VU = {"THANG_MAY", "DICH_VU", "KHACH_THAM"};

    /** Per kind: {total, still CHO_DUYET}, summed over all months and buildings. */
    public static Map<String, int[]> dichVuTheoLoai(List<BaoCaoDong> rows) {
        Map<String, int[]> result = new LinkedHashMap<>();
        for (String loai : LOAI_DICH_VU) {
            result.put(loai, new int[2]);
        }
        for (BaoCaoDong row : rows) {
            int[] dem = result.get(row.loai);
            if (dem == null) {
                continue;
            }
            dem[0] += row.soLuong;
            if ("CHO_DUYET".equals(row.trangThai)) {
                dem[1] += row.soLuong;
            }
        }
        return result;
    }

    /**
     * Booked places per facility (sum of {@code daDat} over its slots), most booked first, at most {@code toiDa}
     * rows. Facilities with no bookings are left out. Two facilities with the same name get " #id" so neither hides.
     */
    public static Map<String, Integer> tienIchTheoLuotDat(List<TienIch> tienIch, int toiDa) {
        List<TienIch> coDat = new ArrayList<>();
        Map<TienIch, Integer> luot = new HashMap<>();
        for (TienIch ti : tienIch) {
            int tong = 0;
            for (TienIch.KhungGio kg : ti.khungGio) {
                tong += kg.daDat;
            }
            if (tong > 0) {
                coDat.add(ti);
                luot.put(ti, tong);
            }
        }
        coDat.sort((a, b) -> luot.get(b) - luot.get(a));
        Map<String, Integer> result = new LinkedHashMap<>();
        for (TienIch ti : coDat.subList(0, Math.min(toiDa, coDat.size()))) {
            result.put(result.containsKey(ti.ten) ? ti.ten + " #" + ti.id : ti.ten, luot.get(ti));
        }
        return result;
    }

    /** Average handling time of finished incidents; {@code soSuCo == 0} when none has finished yet. */
    public static final class ThoiGianXuLy {
        public final int soSuCo;
        public final long trungBinhPhut;

        ThoiGianXuLy(int soSuCo, long trungBinhPhut) {
            this.soSuCo = soSuCo;
            this.trungBinhPhut = trungBinhPhut;
        }
    }

    /**
     * Mean of (hoanTatLuc − taoLuc) over incidents that have a hoanTatLuc (DA_HOAN_TAT, or DA_DONG after it).
     * Timestamps are the backend's ISO UTC strings; unparsable or negative spans are skipped.
     */
    public static ThoiGianXuLy thoiGianXuLyTrungBinh(List<SuCo> suCo) {
        SimpleDateFormat iso = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss", Locale.US);
        iso.setTimeZone(TimeZone.getTimeZone("UTC"));
        long tongMs = 0;
        int dem = 0;
        for (SuCo sc : suCo) {
            if (sc.taoLuc == null || sc.hoanTatLuc == null || sc.taoLuc.length() < 19 || sc.hoanTatLuc.length() < 19) {
                continue;
            }
            try {
                long ms = iso.parse(sc.hoanTatLuc.substring(0, 19)).getTime() - iso.parse(sc.taoLuc.substring(0, 19)).getTime();
                if (ms >= 0) {
                    tongMs += ms;
                    dem++;
                }
            } catch (ParseException ignored) {
                // a malformed timestamp only drops that incident from the average
            }
        }
        return new ThoiGianXuLy(dem, dem == 0 ? 0 : Math.round(tongMs / (double) dem / 60_000));
    }

    /** Incidents reported in {@code thang} (yyyy-MM). */
    public static List<SuCo> suCoTrongThang(List<SuCo> suCo, String thang) {
        List<SuCo> result = new ArrayList<>();
        for (SuCo sc : suCo) {
            if (thang.equals(Thang.cua(sc.taoLuc))) {
                result.add(sc);
            }
        }
        return result;
    }

    /** Incident count per status over all months and buildings, in workflow order. */
    public static Map<String, Integer> suCoTheoTrangThai(List<BaoCaoDong> rows, String[] thuTu) {
        Map<String, Integer> result = new LinkedHashMap<>();
        for (String trangThai : thuTu) {
            result.put(trangThai, 0);
        }
        for (BaoCaoDong row : rows) {
            Integer current = result.get(row.trangThai);
            result.put(row.trangThai, (current == null ? 0 : current) + row.soLuong);
        }
        return result;
    }
}
