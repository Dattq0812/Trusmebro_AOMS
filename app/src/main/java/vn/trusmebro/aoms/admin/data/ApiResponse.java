package vn.trusmebro.aoms.admin.data;

import java.util.LinkedHashMap;
import java.util.Map;

import vn.trusmebro.aoms.admin.model.NguoiDung;

/** Backend envelope: {"thanhCong": true, "duLieu": ...} or {"thanhCong": false, "loi": "..."}. */
public class ApiResponse<T> {
    public boolean thanhCong;
    public T duLieu;
    public String loi;

    /** Login is the one route without the duLieu envelope. */
    public static class DangNhap {
        public String token;
        public NguoiDung nguoiDung;
    }

    public static class PhatHanh {
        public int soLuong;
    }

    /** JSON body builder; Map.of needs API 30 and minSdk is 24. */
    public static Map<String, Object> body(Object... keyValues) {
        Map<String, Object> body = new LinkedHashMap<>();
        for (int i = 0; i < keyValues.length; i += 2) {
            if (keyValues[i + 1] != null) {
                body.put((String) keyValues[i], keyValues[i + 1]);
            }
        }
        return body;
    }
}
