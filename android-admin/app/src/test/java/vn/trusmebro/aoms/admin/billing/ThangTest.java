package vn.trusmebro.aoms.admin.billing;

import static org.junit.Assert.assertEquals;

import org.junit.After;
import org.junit.Before;
import org.junit.Test;

import java.util.TimeZone;

public class ThangTest {
    private final TimeZone macDinh = TimeZone.getDefault();

    @Before
    public void gioVietNam() {
        TimeZone.setDefault(TimeZone.getTimeZone("Asia/Ho_Chi_Minh"));
    }

    @After
    public void traLai() {
        TimeZone.setDefault(macDinh);
    }

    @Test
    public void ngayDauThangKhongBiLuiVeThangTruoc() {
        assertEquals("2026-12", Thang.cua("2026-11-30T17:00:00.000Z"));
        assertEquals("2026-11", Thang.cua("2026-11-30T16:59:59.000Z"));
        assertEquals("2026-12", Thang.cua("2026-12-05"));
        assertEquals("2026-12", Thang.cua("2026-12"));
        assertEquals("", Thang.cua(null));
    }

    @Test
    public void ngayVaSoNgay() {
        assertEquals("2026-12-01", Thang.ngay("2026-11-30T17:00:00.000Z"));
        assertEquals("2026-12-05", Thang.ngay("2026-12-05"));
        assertEquals("", Thang.ngay(null));
        assertEquals(0, Thang.soNgay("2026-12-28", "2026-12-28"));
        assertEquals(4, Thang.soNgay("2026-12-28", "2027-01-01"));
        assertEquals(-1, Thang.soNgay("2027-01-01", "2026-12-31"));
    }
}
