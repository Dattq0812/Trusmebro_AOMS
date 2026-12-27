package vn.trusmebro.aoms.admin.billing;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import vn.trusmebro.aoms.admin.model.HoaDon;

/** Groups GET /api/cong-no (one row per unpaid invoice) into one row per apartment. */
public final class CongNo {
    /** Đề 13: "danh sách căn hộ nợ trên 2 tháng" = more than 2 unpaid monthly invoices. */
    public static final int NGUONG_THANG = 2;

    private CongNo() {
    }

    public static final class CanHoNo {
        public int canHoId;
        public String maCanHo;
        public String tenToaNha;
        public final List<String> thang = new ArrayList<>();
        public BigDecimal tong = BigDecimal.ZERO;
        public boolean quaHan;

        public boolean noTrenNguong() {
            return thang.size() > NGUONG_THANG;
        }
    }

    /** Most months owed first, then largest amount. */
    public static List<CanHoNo> theoCanHo(List<HoaDon> hoaDon) {
        Map<Integer, CanHoNo> map = new LinkedHashMap<>();
        for (HoaDon item : hoaDon) {
            CanHoNo row = map.get(item.canHoId);
            if (row == null) {
                row = new CanHoNo();
                row.canHoId = item.canHoId;
                row.maCanHo = item.maCanHo;
                row.tenToaNha = item.tenToaNha;
                map.put(item.canHoId, row);
            }
            row.thang.add(item.thang);
            row.tong = row.tong.add(item.tongTien);
            row.quaHan |= "QUA_HAN".equals(item.trangThai);
        }
        List<CanHoNo> result = new ArrayList<>(map.values());
        for (CanHoNo row : result) {
            Collections.sort(row.thang);
        }
        result.sort((a, b) -> a.thang.size() != b.thang.size()
                ? b.thang.size() - a.thang.size()
                : b.tong.compareTo(a.tong));
        return result;
    }

    /** Only the apartments with at least one invoice past its due date, in the same order. */
    public static List<CanHoNo> quaHan(List<CanHoNo> rows) {
        List<CanHoNo> result = new ArrayList<>();
        for (CanHoNo row : rows) {
            if (row.quaHan) {
                result.add(row);
            }
        }
        return result;
    }
}
