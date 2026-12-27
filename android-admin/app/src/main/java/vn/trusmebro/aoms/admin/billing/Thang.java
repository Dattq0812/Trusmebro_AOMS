package vn.trusmebro.aoms.admin.billing;

import java.text.ParseException;
import java.text.SimpleDateFormat;
import java.util.Locale;
import java.util.TimeZone;

/** Month (yyyy-MM) of a backend date or timestamp. */
public final class Thang {
    private Thang() {
    }

    /**
     * The backend sends both DATE and TIMESTAMPTZ columns as UTC ISO strings, so 01/12 in Vietnam arrives as
     * "2026-11-30T17:00:00.000Z"; convert to device-local time before taking the month. "" when missing.
     */
    public static String cua(String thoiGianServer) {
        if (thoiGianServer == null || thoiGianServer.length() < 7) {
            return "";
        }
        if (thoiGianServer.length() >= 19 && thoiGianServer.endsWith("Z")) {
            try {
                SimpleDateFormat utc = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss", Locale.US);
                utc.setTimeZone(TimeZone.getTimeZone("UTC"));
                return new SimpleDateFormat("yyyy-MM", Locale.US).format(utc.parse(thoiGianServer.substring(0, 19)));
            } catch (ParseException ignored) {
                // fall through to the plain prefix
            }
        }
        return thoiGianServer.substring(0, 7);
    }
}
