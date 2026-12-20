package vn.trusmebro.aoms.admin.data;

import android.content.Context;

import java.util.List;

import vn.trusmebro.aoms.admin.model.DangKy;
import vn.trusmebro.aoms.admin.model.ThongBao;
import vn.trusmebro.aoms.admin.model.TienIch;

/** Facilities, residents' registrations (backend Phase 5) and notifications (Phase 6). */
public final class ServiceRepository {
    public static final String THANG_MAY = "thang-may/dang-ky";
    public static final String DICH_VU = "dang-ky-dich-vu";
    public static final String KHACH_THAM = "khach-tham";

    private final Context context;
    private final ApiService api;

    public ServiceRepository(Context context) {
        this.context = context.getApplicationContext();
        this.api = ApiClient.get(this.context);
    }

    public List<TienIch> tienIch() throws Exception {
        return ApiClient.goi(context, api.tienIch()).duLieu;
    }

    public void taoTienIch(int toaNhaId, String ten, String moTa, int sucChua) throws Exception {
        ApiClient.goi(context, api.taoTienIch(ApiResponse.body(
                "toaNhaId", toaNhaId, "ten", ten, "moTa", moTa, "sucChua", sucChua)));
    }

    /** batDau/ketThuc: ISO 8601 with offset, e.g. 2026-12-20T18:00:00+07:00 (the backend requires a zone). */
    public void taoKhungGio(int tienIchId, String batDau, String ketThuc, int sucChua) throws Exception {
        ApiClient.goi(context, api.taoKhungGio(tienIchId, ApiResponse.body(
                "batDau", batDau, "ketThuc", ketThuc, "sucChua", sucChua)));
    }

    /** loai: THANG_MAY, DICH_VU or KHACH_THAM. */
    public List<DangKy> dangKy(String loai) throws Exception {
        return ApiClient.goi(context, api.dangKy(loai)).duLieu;
    }

    /** Approve or reject a pending elevator or service registration. */
    public void quyetDinh(String loai, int id, boolean duyet) throws Exception {
        ApiClient.goi(context, api.quyetDinhDangKy(loai, id, duyet ? "duyet" : "tu-choi"));
    }

    public List<ThongBao> thongBao() throws Exception {
        return ApiClient.goi(context, api.thongBao()).duLieu;
    }

    /** Returns how many current residents received it. */
    public int guiThongBao(String tieuDe, String noiDung, String phamVi, Integer toaNhaId, Integer canHoId) throws Exception {
        return ApiClient.goi(context, api.guiThongBao(ApiResponse.body("tieuDe", tieuDe, "noiDung", noiDung,
                "phamVi", phamVi, "toaNhaId", toaNhaId, "canHoId", canHoId))).duLieu.soNguoiNhan;
    }
}
