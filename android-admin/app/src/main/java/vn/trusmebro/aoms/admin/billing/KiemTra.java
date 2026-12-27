package vn.trusmebro.aoms.admin.billing;

import java.math.BigDecimal;
import java.util.Locale;
import java.util.regex.Pattern;

/**
 * Form validation mirrored from the backend validators so users see the error next to the field
 * before sending. Each method returns the error message, or null when the value is valid.
 * The backend still re-validates everything.
 */
public final class KiemTra {
    /** Money columns are NUMERIC(15, 2). */
    private static final BigDecimal SO_TIEN_TOI_DA = new BigDecimal("9999999999999.99");
    private static final Pattern EMAIL = Pattern.compile("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$");
    private static final Pattern SDT = Pattern.compile("^[0-9+ ]{8,20}$");

    private KiemTra() {
    }

    public static String batBuoc(String value, String tenTruong, int doDaiToiDa) {
        if (value == null || value.trim().isEmpty()) {
            return tenTruong + " không được để trống";
        }
        if (value.trim().length() > doDaiToiDa) {
            return tenTruong + " tối đa " + doDaiToiDa + " ký tự";
        }
        return null;
    }

    public static String donGia(String value) {
        return soTien(value, "đơn giá");
    }

    /**
     * A positive amount: accepts "7000" or "7000.5"; rejects zero, negatives, more than 2 decimals and
     * overflow. ten is the lower-case field name used in the messages.
     */
    public static String soTien(String value, String ten) {
        if (value == null || value.trim().isEmpty()) {
            return "Nhập " + ten;
        }
        String tenHoa = Character.toUpperCase(ten.charAt(0)) + ten.substring(1);
        BigDecimal so;
        try {
            so = new BigDecimal(value.trim());
        } catch (NumberFormatException e) {
            return tenHoa + " phải là số";
        }
        if (so.signum() <= 0) {
            return tenHoa + " phải lớn hơn 0";
        }
        if (so.stripTrailingZeros().scale() > 2) {
            return "Tối đa 2 chữ số thập phân";
        }
        if (so.compareTo(SO_TIEN_TOI_DA) > 0) {
            return tenHoa + " quá lớn";
        }
        return null;
    }

    /** Day of the month that exists in every month, as the backend requires. */
    public static String ngayTrongThang(String value) {
        try {
            int ngay = Integer.parseInt(value.trim());
            return ngay >= 1 && ngay <= 28 ? null : "Từ ngày 1 đến 28";
        } catch (RuntimeException e) {
            return "Từ ngày 1 đến 28";
        }
    }

    public static String email(String value) {
        if (value == null || !EMAIL.matcher(value.trim()).matches()) {
            return "Email không hợp lệ";
        }
        return null;
    }

    /** Optional field: empty is fine. */
    public static String sdt(String value) {
        if (value == null || value.trim().isEmpty()) {
            return null;
        }
        return SDT.matcher(value.trim()).matches() ? null : "Số điện thoại 8–20 chữ số";
    }

    /** A number in (0, toiDa] with at most 2 decimals. ten is the field name in lower case. */
    public static String soDuong(String value, String ten, int toiDa) {
        try {
            BigDecimal so = new BigDecimal(value.trim());
            if (so.signum() > 0 && so.compareTo(BigDecimal.valueOf(toiDa)) <= 0 && so.stripTrailingZeros().scale() <= 2) {
                return null;
            }
        } catch (RuntimeException ignored) {
            // null or not a number: same message
        }
        return String.format(Locale.forLanguageTag("vi-VN"), "Nhập %s từ trên 0 đến %,d, tối đa 2 số lẻ", ten, toiDa);
    }

    public static String matKhau(String value) {
        return value == null || value.length() < 8 ? "Mật khẩu ít nhất 8 ký tự" : null;
    }

    public static String idDuong(String value) {
        try {
            return Integer.parseInt(value.trim()) > 0 ? null : "ID phải là số dương";
        } catch (RuntimeException e) {
            return "ID phải là số dương";
        }
    }

    /**
     * Backend base URL: http(s), a host, optional port, no query. Release builds only allow https
     * (network_security_config), so {@code choPhepHttp} is BuildConfig.DEBUG.
     */
    public static String diaChiMayChu(String value, boolean choPhepHttp) {
        if (value == null || value.trim().isEmpty()) {
            return "Nhập địa chỉ máy chủ";
        }
        if (!value.trim().matches("^https?://.*")) {
            return "Bắt đầu bằng http:// hoặc https://";
        }
        java.net.URI uri;
        try {
            uri = new java.net.URI(value.trim());
        } catch (java.net.URISyntaxException e) {
            return "Địa chỉ không hợp lệ";
        }
        String scheme = uri.getScheme();
        if (uri.getHost() == null || uri.getHost().isEmpty()) {
            return "Thiếu tên máy chủ, ví dụ http://10.0.2.2:3000";
        }
        if (uri.getQuery() != null || uri.getFragment() != null) {
            return "Không kèm ? hoặc #";
        }
        return "http".equals(scheme) && !choPhepHttp ? "Bản phát hành chỉ dùng https://" : null;
    }

    /** can_ho.dien_tich is NUMERIC(10, 2) and must be positive. Accepts "65.5"; the UI uses a dot. */
    public static String dienTich(String value) {
        if (value == null || value.trim().isEmpty()) {
            return "Nhập diện tích";
        }
        BigDecimal so;
        try {
            so = new BigDecimal(value.trim());
        } catch (NumberFormatException e) {
            return "Diện tích phải là số, ví dụ 65.5";
        }
        if (so.signum() <= 0) {
            return "Diện tích phải lớn hơn 0";
        }
        if (so.stripTrailingZeros().scale() > 2) {
            return "Tối đa 2 chữ số thập phân";
        }
        return so.compareTo(new BigDecimal("99999999.99")) > 0 ? "Diện tích quá lớn" : null;
    }

    /** Quantity of a THEO_SO_LUONG fee: 0 (not charged) to 1,000,000 with at most 2 decimals. */
    public static String soLuongPhi(String value) {
        try {
            BigDecimal so = new BigDecimal(value.trim());
            if (so.signum() < 0 || so.compareTo(new BigDecimal(1_000_000)) > 0) {
                return "Từ 0 đến 1.000.000";
            }
            return so.stripTrailingZeros().scale() > 2 ? "Tối đa 2 số lẻ" : null;
        } catch (NumberFormatException e) {
            return "Nhập số, 0 nếu không có";
        }
    }

    /** Floor 0 (ground) to 200, the range the backend accepts. */
    public static String tang(String value) {
        try {
            int n = Integer.parseInt(value.trim());
            return n >= 0 && n <= 200 ? null : "Tầng từ 0 đến 200";
        } catch (RuntimeException e) {
            return "Nhập số tầng, từ 0 đến 200";
        }
    }

    /** Capacity: whole number from 1 to {@code toiDa} (a slot may not exceed its facility). */
    public static String sucChua(String value, int toiDa) {
        try {
            int n = Integer.parseInt(value.trim());
            if (n < 1) return "Sức chứa phải lớn hơn 0";
            return n > toiDa ? "Tối đa " + toiDa + " người" : null;
        } catch (RuntimeException e) {
            return "Sức chứa phải là số nguyên";
        }
    }

    /** Slot times in epoch millis; the backend rejects slots that start in the past or end before they start. */
    public static String khungGio(long batDau, long ketThuc, long bayGio) {
        if (batDau <= bayGio) return "Khung giờ phải bắt đầu trong tương lai";
        return ketThuc <= batDau ? "Giờ kết thúc phải sau giờ bắt đầu" : null;
    }

    /** Dates are yyyy-MM-dd, so string order equals date order. End date is optional. */
    public static String ngayKetThuc(String batDau, String ketThuc) {
        if (ketThuc == null || ketThuc.isEmpty() || batDau == null) {
            return null;
        }
        return ketThuc.compareTo(batDau) < 0 ? "Ngày kết thúc không được trước ngày bắt đầu" : null;
    }
}
