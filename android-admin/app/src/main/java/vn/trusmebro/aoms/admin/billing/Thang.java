package vn.trusmebro.aoms.admin.billing;

import java.text.ParseException;
import java.text.SimpleDateFormat;
import java.util.Locale;
import java.util.TimeZone;

/** Day (yyyy-MM-dd) or month (yyyy-MM) of a backend date or timestamp, on this device's calendar. */
public final class Thang {
    private Thang() {
    }

    /**
     * The backend sends both DATE and TIMESTAMPTZ columns as UTC ISO strings, so 01/12 in Vietnam arrives as
     * "2026-11-30T17:00:00.000Z"; convert to device-local time before taking the day. "" when missing.
     */
    public static String ngay(String thoiGianServer) {
        if (thoiGianServer == null || thoiGianServer.length() < 10) {
            return "";
        }
        if (thoiGianServer.length() >= 19 && thoiGianServer.endsWith("Z")) {
            try {
                SimpleDateFormat utc = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss", Locale.US);
                utc.setTimeZone(TimeZone.getTimeZone("UTC"));
                return new SimpleDateFormat("yyyy-MM-dd", Locale.US).format(utc.parse(thoiGianServer.substring(0, 19)));
            } catch (ParseException ignored) {
                // fall through to the plain prefix
            }
        }
        return thoiGianServer.substring(0, 10);
    }

    public static String cua(String thoiGianServer) {
        if (thoiGianServer == null || thoiGianServer.length() < 7) {
            return "";
        }
        return (thoiGianServer.length() < 10 ? thoiGianServer : ngay(thoiGianServer)).substring(0, 7);
    }

    /** Whole days from one yyyy-MM-dd to another; negative when the second is earlier. */
    public static int soNgay(String tu, String den) {
        // java.time needs API 26 and the app supports 24.
        SimpleDateFormat utc = new SimpleDateFormat("yyyy-MM-dd", Locale.US);
        utc.setTimeZone(TimeZone.getTimeZone("UTC"));
        try {
            return (int) ((utc.parse(den).getTime() - utc.parse(tu).getTime()) / 86_400_000L);
        } catch (ParseException e) {
            throw new IllegalArgumentException(e);
        }
    }
}
