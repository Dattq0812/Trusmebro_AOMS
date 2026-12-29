package vn.trusmebro.aoms.admin.billing;

import java.math.BigDecimal;
import java.text.Collator;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.TreeSet;

import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.HoaDon;

/** One person living in the complex: every apartment they are in and what those apartments still owe. */
public final class NguoiO {
    public final CanHo.CuDan thongTin;
    /** Apartment code → role there (CHU_SO_HUU / NGUOI_THUE). */
    public final Map<String, String> canHo = new LinkedHashMap<>();
    public final List<HoaDon> chuaDong = new ArrayList<>();
    /** Months owed (yyyy-MM), oldest first; two apartments owing the same month count once. */
    public final TreeSet<String> thangNo = new TreeSet<>();
    public BigDecimal tongNo = BigDecimal.ZERO;

    private NguoiO(CanHo.CuDan thongTin) {
        this.thongTin = thongTin;
    }

    public boolean noTrenNguong() {
        return thangNo.size() > CongNo.NGUONG_THANG;
    }

    /** Search box match on name, email, phone or apartment code; accents and case are ignored. */
    public boolean khop(String tuKhoa) {
        String q = CanHo.boDau(tuKhoa).trim();
        return CanHo.boDau(thongTin.hoTen).contains(q) || CanHo.boDau(thongTin.email).contains(q)
                || CanHo.boDau(thongTin.sdt).contains(q) || CanHo.boDau(canHo.keySet().toString()).contains(q);
    }

    /**
     * Everyone currently living in {@code canHo}, most months owed first, then by name. Invoices belong to
     * apartments, so all residents of one share its debt, except months before the person moved in.
     */
    public static List<NguoiO> gom(List<CanHo> canHo, List<HoaDon> congNo) {
        Map<Integer, NguoiO> map = new LinkedHashMap<>();
        for (CanHo can : canHo) {
            for (CanHo.CuDan cuDan : can.cuDan) {
                NguoiO nguoi = map.computeIfAbsent(cuDan.id, id -> new NguoiO(cuDan));
                nguoi.canHo.put(can.maCanHo, cuDan.vaiTroCuDan);
                String thangVao = Thang.cua(cuDan.batDau);
                for (HoaDon hd : congNo) {
                    if (hd.canHoId == can.id && hd.thang.compareTo(thangVao) >= 0) {
                        nguoi.chuaDong.add(hd);
                        nguoi.thangNo.add(hd.thang);
                        nguoi.tongNo = nguoi.tongNo.add(hd.tongTien);
                    }
                }
            }
        }
        List<NguoiO> result = new ArrayList<>(map.values());
        Collator tenViet = Collator.getInstance(Locale.forLanguageTag("vi-VN"));
        result.sort((a, b) -> a.thangNo.size() != b.thangNo.size()
                ? b.thangNo.size() - a.thangNo.size()
                : tenViet.compare(a.thongTin.hoTen, b.thongTin.hoTen));
        return result;
    }
}
