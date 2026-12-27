package vn.trusmebro.aoms.admin.model;

import java.math.BigDecimal;
import java.text.Normalizer;
import java.util.ArrayList;
import java.util.Collection;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Set;

/** GET /api/can-ho(/:id). Gson maps NUMERIC strings such as "75.50" straight into BigDecimal. */
public class CanHo {
    public int id;
    public int toaNhaId;
    public String tenToaNha;
    public String maCanHo;
    public BigDecimal dienTich;
    /** Null until the manager enters it. */
    public Integer tang;
    /** Currently active residents, owners first (both the list and GET /api/can-ho/:id fill it). */
    public List<CuDan> cuDan = new ArrayList<>();

    public CanHo() {
    }

    public CanHo(int id, int toaNhaId, String maCanHo, String tenToaNha, BigDecimal dienTich) {
        this.id = id;
        this.toaNhaId = toaNhaId;
        this.maCanHo = maCanHo;
        this.tenToaNha = tenToaNha;
        this.dienTich = dienTich;
    }

    /** Names of current residents with this role (CHU_SO_HUU / NGUOI_THUE), or of everyone when null. */
    public List<String> hoTen(String vaiTroCuDan) {
        List<String> ten = new ArrayList<>();
        for (CuDan c : cuDan) {
            if (vaiTroCuDan == null || vaiTroCuDan.equals(c.vaiTroCuDan)) {
                ten.add(c.hoTen);
            }
        }
        return ten;
    }

    /** Nobody is registered here today, neither an owner nor a tenant. */
    public boolean trong() {
        return cuDan.isEmpty();
    }

    public static int soTrong(Collection<CanHo> canHo) {
        int n = 0;
        for (CanHo item : canHo) {
            n += item.trong() ? 1 : 0;
        }
        return n;
    }

    /** Share of apartments with someone in them, 0-100. Rounded down, so 100 means not one is empty. */
    public static int phanTramLapDay(int soTrong, int tong) {
        return tong == 0 ? 0 : (tong - soTrong) * 100 / tong;
    }

    /** How many different people live in these apartments; someone with two apartments counts once. */
    public static int soCuDan(Collection<CanHo> canHo) {
        Set<Integer> id = new HashSet<>();
        for (CanHo item : canHo) {
            for (CuDan c : item.cuDan) {
                id.add(c.id);
            }
        }
        return id.size();
    }

    /**
     * Search box match on apartment code, building, or a resident's name, email or phone.
     * Accents and case are ignored, so "binh minh" finds "Bình Minh".
     */
    public boolean khop(String tuKhoa) {
        String q = boDau(tuKhoa).trim();
        if (q.isEmpty()) {
            return true;
        }
        if (boDau(maCanHo).contains(q) || boDau(tenToaNha).contains(q)) {
            return true;
        }
        for (CuDan c : cuDan) {
            if (boDau(c.hoTen).contains(q) || boDau(c.email).contains(q) || boDau(c.sdt).contains(q)) {
                return true;
            }
        }
        return false;
    }

    public static String boDau(String s) {
        if (s == null) {
            return "";
        }
        // NFD splits "ì" into "i" + a combining mark; "đ" has no decomposition so it is mapped by hand.
        return Normalizer.normalize(s, Normalizer.Form.NFD).replaceAll("\\p{M}", "")
                .replace('đ', 'd').replace('Đ', 'D').toLowerCase(Locale.ROOT);
    }

    public static class CuDan {
        public int id;
        public String email;
        public String hoTen;
        public String sdt;
        /** CHU_SO_HUU or NGUOI_THUE */
        public String vaiTroCuDan;
        public String batDau;
        public String ketThuc;
    }
}
