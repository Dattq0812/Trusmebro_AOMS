package vn.trusmebro.aoms.admin.ui;

import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import org.junit.After;
import org.junit.Before;
import org.junit.Test;

import java.util.TimeZone;

/** The date filter compares calendar days in the device's time zone, not the backend's UTC. */
public class LocNgayTest {
    private final TimeZone macDinh = TimeZone.getDefault();
    private final LocNgay loc = new LocNgay();

    @Before
    public void gioVietNam() {
        TimeZone.setDefault(TimeZone.getTimeZone("Asia/Ho_Chi_Minh"));
    }

    @After
    public void traLai() {
        TimeZone.setDefault(macDinh);
    }

    @Test
    public void chuaChonThiHienTatCa() {
        assertTrue(loc.khop("2026-12-26T17:30:00.000Z"));
        assertTrue(loc.khop(null));
    }

    @Test
    public void tinhTheoNgayVietNam() {
        loc.dat("2026-12-27", "2026-12-27");
        assertTrue(loc.khop("2026-12-26T17:30:00.000Z"));  // 00:30 on the 27th in Vietnam
        assertFalse(loc.khop("2026-12-26T16:59:59.000Z")); // 23:59 on the 26th
        assertFalse(loc.khop("2026-12-27T17:00:00.000Z")); // 00:00 on the 28th
    }

    @Test
    public void khoangNgayTinhCaHaiDau() {
        loc.dat("2026-12-01", "2026-12-03");
        assertTrue(loc.khop("2026-12-01T03:00:00.000Z"));
        assertTrue(loc.khop("2026-12-03T03:00:00.000Z"));
        assertFalse(loc.khop("2026-12-04T03:00:00.000Z"));
        assertFalse(loc.khop(null));
    }
}
