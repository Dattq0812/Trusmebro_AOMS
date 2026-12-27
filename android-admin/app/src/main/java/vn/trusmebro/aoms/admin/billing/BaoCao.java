package vn.trusmebro.aoms.admin.billing;

import java.math.BigDecimal;
import java.math.RoundingMode;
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
import vn.trusmebro.aoms.admin.model.DatTienIch;
import vn.trusmebro.aoms.admin.model.SuCo;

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

    /** Share of the money already collected, 0-100. Rounded down, so 100 means nothing is left to collect. */
    public static int phanTramThu(BigDecimal daThu, BigDecimal tong) {
        return tong.signum() == 0 ? 0 : daThu.multiply(BigDecimal.valueOf(100)).divide(tong, 0, RoundingMode.DOWN).intValue();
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
     * Places booked per facility for slots in {@code thang} (yyyy-MM), most used first, at most {@code toiDa} rows.
     * Facilities nobody booked are left out. Two facilities with the same name get " #id" so neither hides.
     */
    public static Map<String, Integer> tienIchTheoLuotDat(List<DatTienIch> datCho, String thang, int toiDa) {
        Map<Integer, String> ten = new HashMap<>();
        Map<Integer, Integer> luot = new LinkedHashMap<>();
        for (DatTienIch dat : datCho) {
            if (thang.equals(Thang.cua(dat.batDau))) {
                ten.put(dat.tienIchId, dat.tenTienIch);
                luot.merge(dat.tienIchId, dat.soLuong, Integer::sum);
            }
        }
        List<Integer> ids = new ArrayList<>(luot.keySet());
        ids.sort((a, b) -> luot.get(b) - luot.get(a));
        Map<String, Integer> result = new LinkedHashMap<>();
        for (int id : ids.subList(0, Math.min(toiDa, ids.size()))) {
            result.put(result.containsKey(ten.get(id)) ? ten.get(id) + " #" + id : ten.get(id), luot.get(id));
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
