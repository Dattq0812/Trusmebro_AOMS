package vn.aoms.admin.data;

import org.json.JSONArray;
import org.json.JSONObject;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import vn.aoms.admin.model.KhoanPhi;

/** Fees and invoice issuing (backend Phase 3: src/routes/billing.js). */
public final class BillingRepository {
    private final ApiClient api;

    public BillingRepository(Session session) {
        this.api = new ApiClient(session);
    }

    /** GET /api/khoan-phi: every building's fees (admin sees all). */
    public List<KhoanPhi> khoanPhi() throws Exception {
        JSONArray items = api.get("/api/khoan-phi").getJSONArray("duLieu");
        List<KhoanPhi> result = new ArrayList<>(items.length());
        for (int i = 0; i < items.length(); i++) {
            result.add(KhoanPhi.fromJson(items.getJSONObject(i)));
        }
        return result;
    }

    /** GET /api/hoa-don?thang=: apartment id to invoice total for invoices already issued that month. */
    public Map<Integer, BigDecimal> hoaDonDaPhatHanh(String thang) throws Exception {
        JSONArray items = api.get("/api/hoa-don?thang=" + thang).getJSONArray("duLieu");
        Map<Integer, BigDecimal> result = new HashMap<>();
        for (int i = 0; i < items.length(); i++) {
            JSONObject invoice = items.getJSONObject(i);
            result.put(invoice.getInt("canHoId"), new BigDecimal(invoice.get("tongTien").toString()));
        }
        return result;
    }

    /**
     * POST /api/hoa-don/phat-hanh for all apartments. The backend skips apartments that already have
     * an invoice for {@code thang} or whose building has no fee, so the returned count can be 0.
     */
    public int phatHanh(String thang, String hanNop) throws Exception {
        JSONObject body = new JSONObject().put("thang", thang).put("hanNop", hanNop);
        return api.post("/api/hoa-don/phat-hanh", body).getJSONObject("duLieu").getInt("soLuong");
    }
}
