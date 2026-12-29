package vn.trusmebro.aoms.admin.data;

import android.content.Context;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import vn.trusmebro.aoms.admin.model.HoaDon;
import vn.trusmebro.aoms.admin.model.KhoanPhi;
import vn.trusmebro.aoms.admin.model.SoLuongPhi;
import vn.trusmebro.aoms.admin.model.ThanhToan;

/** Fees, invoices, payments and debts (backend Phase 3: src/routes/billing.js). */
public final class BillingRepository {
    private final Context context;
    private final ApiService api;

    public BillingRepository(Context context) {
        this.context = context.getApplicationContext();
        this.api = ApiClient.get(this.context);
    }

    public List<KhoanPhi> khoanPhi() throws Exception {
        return ApiClient.goi(context, api.khoanPhi()).duLieu;
    }

    public KhoanPhi taoKhoanPhi(int toaNhaId, String ten, String cachTinh, BigDecimal donGia, String chuKy) throws Exception {
        return ApiClient.goi(context, api.taoKhoanPhi(ApiResponse.body(
                "toaNhaId", toaNhaId, "ten", ten, "cachTinh", cachTinh, "donGia", donGia, "chuKy", chuKy))).duLieu;
    }

    /** The backend does not allow moving a fee to another building, so toaNhaId is not sent. */
    public KhoanPhi suaKhoanPhi(int id, String ten, String cachTinh, BigDecimal donGia, String chuKy) throws Exception {
        return ApiClient.goi(context, api.suaKhoanPhi(id, ApiResponse.body(
                "ten", ten, "cachTinh", cachTinh, "donGia", donGia, "chuKy", chuKy))).duLieu;
    }

    /** What every apartment of the fee's building will be charged for in {@code thang}. */
    public List<SoLuongPhi> soLuong(int khoanPhiId, String thang) throws Exception {
        return ApiClient.goi(context, api.soLuongPhi(khoanPhiId, thang)).duLieu;
    }

    /** soLuong: apartment id to quantity; apartments left out keep what they have. */
    public List<SoLuongPhi> luuSoLuong(int khoanPhiId, String thang, Map<Integer, BigDecimal> soLuong) throws Exception {
        List<Map<String, Object>> rows = new ArrayList<>();
        for (Map.Entry<Integer, BigDecimal> e : soLuong.entrySet()) {
            rows.add(ApiResponse.body("canHoId", e.getKey(), "soLuong", e.getValue()));
        }
        return ApiClient.goi(context, api.luuSoLuongPhi(khoanPhiId, ApiResponse.body("thang", thang, "soLuong", rows))).duLieu;
    }

    /** Quantities of every THEO_SO_LUONG fee, for {@link vn.trusmebro.aoms.admin.billing.TinhPhi}. */
    public Map<Integer, Map<Integer, BigDecimal>> soLuongTheoPhi(List<KhoanPhi> khoanPhi, String thang) throws Exception {
        Map<Integer, Map<Integer, BigDecimal>> result = new HashMap<>();
        for (KhoanPhi phi : khoanPhi) {
            if (!KhoanPhi.THEO_SO_LUONG.equals(phi.cachTinh)) {
                continue;
            }
            Map<Integer, BigDecimal> cuaPhi = new HashMap<>();
            try {
                for (SoLuongPhi row : soLuong(phi.id, thang)) {
                    cuaPhi.put(row.canHoId, row.soLuong);
                }
            } catch (ApiException e) {
                if (e.status == 404) {
                    return Collections.emptyMap(); // older server: charges 1 per apartment
                }
                throw e;
            }
            result.put(phi.id, cuaPhi);
        }
        return result;
    }

    /** Apartment id to invoice total for invoices already issued in {@code thang}. */
    public Map<Integer, BigDecimal> hoaDonDaPhatHanh(String thang) throws Exception {
        Map<Integer, BigDecimal> result = new HashMap<>();
        for (HoaDon hoaDon : hoaDonCuaThang(thang)) {
            result.put(hoaDon.canHoId, hoaDon.tongTien);
        }
        return result;
    }

    public List<HoaDon> hoaDonCuaThang(String thang) throws Exception {
        return ApiClient.goi(context, api.hoaDon(thang)).duLieu;
    }

    /** Every invoice keyed by id, used to label payments with apartment and month. */
    public Map<Integer, HoaDon> tatCaHoaDon() throws Exception {
        Map<Integer, HoaDon> result = new HashMap<>();
        for (HoaDon hoaDon : ApiClient.goi(context, api.hoaDon(null)).duLieu) {
            result.put(hoaDon.id, hoaDon);
        }
        return result;
    }

    // ponytail: GET /api/hoa-don has no apartment filter, so this filters every invoice on the device;
    // add ?canHoId= to the backend if the invoice table grows large.
    /** One apartment's invoices, newest month first. */
    public List<HoaDon> hoaDonCuaCanHo(int canHoId) throws Exception {
        List<HoaDon> result = new ArrayList<>();
        for (HoaDon hoaDon : ApiClient.goi(context, api.hoaDon(null)).duLieu) {
            if (hoaDon.canHoId == canHoId) {
                result.add(hoaDon);
            }
        }
        Collections.sort(result, (a, b) -> b.thang.compareTo(a.thang));
        return result;
    }

    public HoaDon chiTietHoaDon(int id) throws Exception {
        return ApiClient.goi(context, api.chiTietHoaDon(id)).duLieu;
    }

    public void themKhoanPhatSinh(int hoaDonId, String tenKhoan, BigDecimal soLuong, BigDecimal donGia) throws Exception {
        ApiClient.goi(context, api.themKhoanPhatSinh(hoaDonId, ApiResponse.body(
                "tenKhoan", tenKhoan, "soLuong", soLuong, "donGia", donGia)));
    }

    public void xoaKhoanPhatSinh(int hoaDonId, int khoanId) throws Exception {
        ApiClient.goi(context, api.xoaKhoanPhatSinh(hoaDonId, khoanId));
    }

    /** The receipt, or null when the invoice has none yet (backend answers 404). */
    public HoaDon.BienLai bienLai(int hoaDonId) throws Exception {
        try {
            return ApiClient.goi(context, api.bienLai(hoaDonId)).duLieu;
        } catch (ApiException e) {
            if (e.status == 404) {
                return null;
            }
            throw e;
        }
    }

    /**
     * POST /api/hoa-don/phat-hanh for all apartments. The backend skips apartments that already have
     * an invoice for {@code thang} or whose building has no fee, so the returned count can be 0.
     */
    public int phatHanh(String thang, String hanNop) throws Exception {
        return ApiClient.goi(context, api.phatHanh(ApiResponse.body("thang", thang, "hanNop", hanNop))).duLieu.soLuong;
    }

    /** Filtered here, not by ?trangThai=: older backends answer 400 to CHO_XAC_NHAN. */
    public List<ThanhToan> thanhToanChoDuyet() throws Exception {
        List<ThanhToan> cho = new ArrayList<>();
        for (ThanhToan tt : ApiClient.goi(context, api.thanhToan(null)).duLieu) {
            if (tt.choXuLy()) {
                cho.add(tt);
            }
        }
        return cho;
    }

    /** Approve: backend marks the invoice paid and issues a receipt in one transaction. */
    public void duyet(int thanhToanId) throws Exception {
        ApiClient.goi(context, api.duyetThanhToan(thanhToanId));
    }

    public void tuChoi(int thanhToanId) throws Exception {
        ApiClient.goi(context, api.tuChoiThanhToan(thanhToanId));
    }

    /** Accepted payments, newest first. */
    public List<ThanhToan> thanhToanDaThu() throws Exception {
        return ApiClient.goi(context, api.thanhToan("DA_DUYET")).duLieu;
    }

    public List<HoaDon> congNo() throws Exception {
        return ApiClient.goi(context, api.congNo()).duLieu;
    }

    /** Every payment one resident has sent, newest first. */
    public List<ThanhToan> thanhToanCuaNguoi(int nguoiDungId) throws Exception {
        List<ThanhToan> result = new ArrayList<>();
        for (ThanhToan tt : ApiClient.goi(context, api.thanhToan(null)).duLieu) {
            if (tt.nguoiDungId == nguoiDungId) {
                result.add(tt);
            }
        }
        return result;
    }
}
