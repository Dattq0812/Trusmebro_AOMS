package vn.trusmebro.aoms.admin.ui;

import static org.junit.Assert.assertEquals;

import org.junit.Test;

import java.time.Instant;

/** Default due date of the invoices for a month. */
public class HanNopTest {
    private static String han(String thang, String homNay) {
        long utc = Instant.parse(homNay + "T00:00:00Z").toEpochMilli();
        return Instant.ofEpochMilli(InvoiceFragment.hanMacDinh(thang, utc)).toString().substring(0, 10);
    }

    @Test
    public void thangNayLaNgay10ThangSau() {
        assertEquals("2027-01-10", han("2026-12", "2026-12-22"));
    }

    @Test
    public void dungNgay10VanConHan() {
        assertEquals("2026-12-10", han("2026-11", "2026-12-10"));
    }

    @Test
    public void thangCuDaQuaHanThiTinhTuHomNay() {
        assertEquals("2027-01-01", han("2026-07", "2026-12-22"));
    }
}
