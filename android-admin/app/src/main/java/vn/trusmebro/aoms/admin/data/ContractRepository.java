package vn.trusmebro.aoms.admin.data;

import android.content.Context;
import android.net.Uri;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.math.BigDecimal;
import java.util.Collections;
import java.util.List;

import okhttp3.MediaType;
import okhttp3.RequestBody;
import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.model.HopDong;

/** Leases (backend src/routes/contracts.js). The owner and the tenant confirm the PDF in the resident app. */
public final class ContractRepository {
    /** Same limit as the backend (MAX_CONTRACT_PDF_BYTES). */
    private static final int PDF_TOI_DA = 10 * 1024 * 1024;

    private final Context context;
    private final ApiService api;

    public ContractRepository(Context context) {
        this.context = context.getApplicationContext();
        this.api = ApiClient.get(this.context);
    }

    /** One apartment's leases, newest first. */
    public List<HopDong> cuaCanHo(int canHoId) throws Exception {
        return danhSach(canHoId);
    }

    /** Every lease of the building(s), newest first. */
    public List<HopDong> tatCa() throws Exception {
        return danhSach(null);
    }

    /** Empty on a backend without leases, so the apartment and the home screen still open. */
    private List<HopDong> danhSach(Integer canHoId) throws Exception {
        try {
            return ApiClient.goi(context, api.hopDong(canHoId)).duLieu;
        } catch (ApiException e) {
            if (e.status == 404) {
                return Collections.emptyList();
            }
            throw e;
        }
    }

    public HopDong chiTiet(int id) throws Exception {
        return ApiClient.goi(context, api.chiTietHopDong(id)).duLieu;
    }

    /** Creates a draft; ketThuc and dieuKhoan may be null. Both people must live in the apartment for the whole term. */
    public HopDong tao(int canHoId, int chuSoHuuId, int nguoiThueId, String batDau, String ketThuc, BigDecimal tienThue,
                       BigDecimal tienDatCoc, int ngayPhatHanh, int ngayDenHan, String dieuKhoan) throws Exception {
        return ApiClient.goi(context, api.taoHopDong(ApiResponse.body(
                "canHoId", canHoId, "nguoiChoThueId", chuSoHuuId, "nguoiThueId", nguoiThueId,
                "ngayBatDau", batDau, "ngayKetThuc", ketThuc, "tienThue", tienThue, "tienDatCoc", tienDatCoc,
                "ngayPhatHanh", ngayPhatHanh, "ngayDenHan", ngayDenHan, "dieuKhoan", dieuKhoan))).duLieu;
    }

    public void dinhKemPdf(int id, Uri tep) throws Exception {
        ApiClient.goi(context, api.dinhKemHopDong(id, RequestBody.create(doc(tep), MediaType.get("application/pdf"))));
    }

    public void ky(int id) throws Exception {
        ApiClient.goi(context, api.kyHopDong(id));
    }

    /** ngay is the last day of the lease (yyyy-MM-dd); lyDo may be null. */
    public void chamDut(int id, String ngay, String lyDo) throws Exception {
        ApiClient.goi(context, api.chamDutHopDong(id, ApiResponse.body("ngayChamDut", ngay, "lyDo", lyDo)));
    }

    private byte[] doc(Uri tep) throws ApiException {
        try (InputStream in = context.getContentResolver().openInputStream(tep)) {
            if (in == null) {
                throw new IOException();
            }
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            byte[] buffer = new byte[64 * 1024];
            for (int n; (n = in.read(buffer)) != -1; ) {
                out.write(buffer, 0, n);
                if (out.size() > PDF_TOI_DA) {
                    throw new ApiException(413, context.getString(R.string.pdf_qua_lon));
                }
            }
            return out.toByteArray();
        } catch (IOException | SecurityException e) {
            throw new ApiException(0, context.getString(R.string.khong_doc_duoc_tep)); // not a network problem
        }
    }
}
