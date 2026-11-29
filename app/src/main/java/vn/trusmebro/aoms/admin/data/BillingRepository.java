package vn.trusmebro.aoms.admin.data;

import android.content.Context;

import java.math.BigDecimal;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import vn.trusmebro.aoms.admin.model.HoaDon;
import vn.trusmebro.aoms.admin.model.KhoanPhi;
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

    public KhoanPhi taoKhoanPhi(int toaNhaId, String ten, String cachTinh, BigDecimal donGia) throws Exception {
        return ApiClient.goi(context, api.taoKhoanPhi(ApiResponse.body(
                "toaNhaId", toaNhaId, "ten", ten, "cachTinh", cachTinh, "donGia", donGia))).duLieu;
    }

    /** The backend does not allow moving a fee to another building, so toaNhaId is not sent. */
    public KhoanPhi suaKhoanPhi(int id, String ten, String cachTinh, BigDecimal donGia) throws Exception {
        return ApiClient.goi(context, api.suaKhoanPhi(id, ApiResponse.body(
                "ten", ten, "cachTinh", cachTinh, "donGia", donGia))).duLieu;
    }

    /** Apartment id to invoice total for invoices already issued in {@code thang}. */
    public Map<Integer, BigDecimal> hoaDonDaPhatHanh(String thang) throws Exception {
        Map<Integer, BigDecimal> result = new HashMap<>();
        for (HoaDon hoaDon : ApiClient.goi(context, api.hoaDon(thang)).duLieu) {
            result.put(hoaDon.canHoId, hoaDon.tongTien);
        }
        return result;
    }

    /** Every invoice keyed by id, used to label payments with apartment and month. */
    public Map<Integer, HoaDon> tatCaHoaDon() throws Exception {
        Map<Integer, HoaDon> result = new HashMap<>();
        for (HoaDon hoaDon : ApiClient.goi(context, api.hoaDon(null)).duLieu) {
            result.put(hoaDon.id, hoaDon);
        }
        return result;
    }

    /**
     * POST /api/hoa-don/phat-hanh for all apartments. The backend skips apartments that already have
     * an invoice for {@code thang} or whose building has no fee, so the returned count can be 0.
     */
    public int phatHanh(String thang, String hanNop) throws Exception {
        return ApiClient.goi(context, api.phatHanh(ApiResponse.body("thang", thang, "hanNop", hanNop))).duLieu.soLuong;
    }

    public List<ThanhToan> thanhToanChoDuyet() throws Exception {
        return ApiClient.goi(context, api.thanhToan("CHO_DUYET")).duLieu;
    }

    /** Approve: backend marks the invoice paid and issues a receipt in one transaction. */
    public void duyet(int thanhToanId) throws Exception {
        ApiClient.goi(context, api.duyetThanhToan(thanhToanId));
    }

    public void tuChoi(int thanhToanId) throws Exception {
        ApiClient.goi(context, api.tuChoiThanhToan(thanhToanId));
    }

    public List<HoaDon> congNo() throws Exception {
        return ApiClient.goi(context, api.congNo()).duLieu;
    }
}
