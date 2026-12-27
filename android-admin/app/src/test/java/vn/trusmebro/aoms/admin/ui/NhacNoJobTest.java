package vn.trusmebro.aoms.admin.ui;

import static org.junit.Assert.assertEquals;

import org.junit.Test;

import java.util.Calendar;
import java.util.GregorianCalendar;

public class NhacNoJobTest {
    private static final long PHUT = 60_000L;

    @Test
    public void henLuc8GioKeTiep() {
        assertEquals(90 * PHUT, NhacNoJob.choDen(8, luc(6, 30)));
        assertEquals(24 * 60 * PHUT, NhacNoJob.choDen(8, luc(8, 0)));  // just ran: tomorrow, not again now
        assertEquals(23 * 60 * PHUT, NhacNoJob.choDen(8, luc(9, 0)));
    }

    /** 31/12, so "tomorrow" also crosses the year. */
    private static Calendar luc(int gio, int phut) {
        return new GregorianCalendar(2026, Calendar.DECEMBER, 31, gio, phut);
    }
}
