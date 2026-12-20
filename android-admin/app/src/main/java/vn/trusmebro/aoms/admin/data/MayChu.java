package vn.trusmebro.aoms.admin.data;

import android.content.Context;
import android.content.SharedPreferences;

import vn.trusmebro.aoms.admin.BuildConfig;

/**
 * Which backend the app talks to, chosen at runtime (login screen or "Tôi" tab) instead of only at
 * build time. Stored apart from the session so logging out keeps the choice.
 */
public final class MayChu {
    /** Android emulator: 10.0.2.2 is the host computer's localhost. */
    public static final String EMULATOR = "http://10.0.2.2:3000";
    /** The team's deployed backend (Render free tier sleeps; the first call can take about a minute). */
    public static final String RENDER = "https://trusmebro-aoms-backend.onrender.com";
    /** Real phone over USB after `adb reverse tcp:3000 tcp:3000`. */
    public static final String LOCALHOST = "http://localhost:3000";

    private static final String PREFS = "may_chu";
    private static final String KEY_URL = "base_url";

    private MayChu() {
    }

    /** The chosen base URL, or the build default (-PapiBaseUrl, else the emulator). No trailing slash. */
    public static String hienTai(Context context) {
        return prefs(context).getString(KEY_URL, chuanHoa(BuildConfig.API_BASE_URL));
    }

    /** Saves a URL already checked with {@code KiemTra.diaChiMayChu}; the next API call uses it. */
    public static void doi(Context context, String url) {
        prefs(context).edit().putString(KEY_URL, chuanHoa(url)).apply();
    }

    /** "https://x.onrender.com/" → "https://x.onrender.com". */
    public static String chuanHoa(String url) {
        String s = url.trim();
        while (s.endsWith("/")) {
            s = s.substring(0, s.length() - 1);
        }
        return s;
    }

    private static SharedPreferences prefs(Context context) {
        return context.getApplicationContext().getSharedPreferences(PREFS, Context.MODE_PRIVATE);
    }
}
