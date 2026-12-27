package vn.trusmebro.aoms.admin.billing;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import org.junit.Test;

import java.math.BigDecimal;
import java.util.Arrays;
import java.util.List;

import vn.trusmebro.aoms.admin.model.HoaDon;

public class CongNoTest {
    private static HoaDon hd(int canHoId, String ma, String thang, String tien, String trangThai) {
        HoaDon h = new HoaDon();
        h.canHoId = canHoId;
        h.maCanHo = ma;
        h.tenToaNha = "Tòa A";
        h.thang = thang;
        h.tongTien = new BigDecimal(tien);
        h.trangThai = trangThai;
        return h;
    }

    @Test
    public void gopTheoCanHoVaSapXepTheoSoThangNo() {
        List<CongNo.CanHoNo> rows = CongNo.theoCanHo(Arrays.asList(
                hd(1, "A-101", "2026-11", "500000", "CHUA_THANH_TOAN"),
                hd(2, "A-102", "2026-09", "400000", "QUA_HAN"),
                hd(2, "A-102", "2026-11", "400000", "CHUA_THANH_TOAN"),
                hd(2, "A-102", "2026-10", "400000", "QUA_HAN")));

        assertEquals(2, rows.size());
        CongNo.CanHoNo dau = rows.get(0);
        assertEquals("A-102", dau.maCanHo);
        assertEquals(Arrays.asList("2026-09", "2026-10", "2026-11"), dau.thang);
        assertEquals(new BigDecimal("1200000"), dau.tong);
        assertTrue(dau.quaHan);
        assertTrue(dau.noTrenNguong());

        CongNo.CanHoNo sau = rows.get(1);
        assertEquals("A-101", sau.maCanHo);
        assertFalse(sau.quaHan);
        assertFalse(sau.noTrenNguong());
    }

    @Test
    public void nhacHangNgayChiGomCanCoHoaDonQuaHan() {
        List<CongNo.CanHoNo> rows = CongNo.quaHan(CongNo.theoCanHo(Arrays.asList(
                hd(1, "A-101", "2026-11", "500000", "CHUA_THANH_TOAN"),
                hd(2, "A-102", "2026-11", "400000", "QUA_HAN"),
                hd(3, "A-103", "2026-10", "300000", "QUA_HAN"),
                hd(3, "A-103", "2026-11", "300000", "CHUA_THANH_TOAN"))));
        assertEquals(2, rows.size());
        assertEquals("A-103", rows.get(0).maCanHo);
        assertEquals(new BigDecimal("600000"), rows.get(0).tong); // the whole debt, not only the overdue month
        assertEquals("A-102", rows.get(1).maCanHo);
    }

    @Test
    public void haiThangChuaTinhLaNoTrenHaiThang() {
        List<CongNo.CanHoNo> rows = CongNo.theoCanHo(Arrays.asList(
                hd(1, "A-101", "2026-10", "1", "QUA_HAN"),
                hd(1, "A-101", "2026-11", "1", "CHUA_THANH_TOAN")));
        assertFalse(rows.get(0).noTrenNguong());
    }
}
