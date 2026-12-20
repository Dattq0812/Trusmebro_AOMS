package vn.trusmebro.aoms.admin.ui;

import static org.junit.Assert.assertEquals;

import org.junit.After;
import org.junit.Test;

import java.util.TimeZone;

/** Slot times are sent with the device's offset, which the backend requires. */
public class KhungGioIsoTest {
    private final TimeZone goc = TimeZone.getDefault();

    @After
    public void khoiPhuc() {
        TimeZone.setDefault(goc);
    }

    @Test
    public void gioVietNamCoMuiGioCong7() {
        TimeZone.setDefault(TimeZone.getTimeZone("Asia/Ho_Chi_Minh"));
        assertEquals("2026-12-20T18:00:00+07:00", ServicesFragment.isoCoMuiGio("2026-12-20", new int[]{18, 0}));
        assertEquals("2026-01-01T07:05:00+07:00", ServicesFragment.isoCoMuiGio("2026-01-01", new int[]{7, 5}));
    }

    @Test
    public void gioUtcDungZ() {
        TimeZone.setDefault(TimeZone.getTimeZone("UTC"));
        assertEquals("2026-12-20T18:00:00Z", ServicesFragment.isoCoMuiGio("2026-12-20", new int[]{18, 0}));
    }
}
