package vn.trusmebro.aoms.admin.data;

import android.content.Context;

import java.util.List;

import vn.trusmebro.aoms.admin.model.NguoiDung;
import vn.trusmebro.aoms.admin.model.SuCo;

/** Incidents (backend Phase 4: src/routes/incidents.js). The backend enforces who may do what. */
public final class IncidentRepository {
    private final Context context;
    private final ApiService api;

    public IncidentRepository(Context context) {
        this.context = context.getApplicationContext();
        this.api = ApiClient.get(this.context);
    }

    /** trangThai = null for every status. */
    public List<SuCo> danhSach(String trangThai) throws Exception {
        return ApiClient.goi(context, api.suCo(trangThai)).duLieu;
    }

    public SuCo chiTiet(int id) throws Exception {
        return ApiClient.goi(context, api.chiTietSuCo(id)).duLieu;
    }

    /** QUAN_LY: MOI → DA_TIEP_NHAN. */
    public void tiepNhan(int id) throws Exception {
        ApiClient.goi(context, api.tiepNhanSuCo(id));
    }

    /** QUAN_LY: assign (or reassign) to a KY_THUAT account. */
    public void phanCong(int id, int nhanVienId) throws Exception {
        ApiClient.goi(context, api.phanCongSuCo(id, ApiResponse.body("nhanVienId", nhanVienId)));
    }

    // ponytail: first 100 technicians by name; add search (?q=) if a team ever outgrows one list.
    /** QUAN_LY: technicians to choose from when assigning. */
    public List<NguoiDung> kyThuat() throws Exception {
        return ApiClient.goi(context, api.kyThuat()).duLieu;
    }

    /** KY_THUAT: DA_TIEP_NHAN → DANG_XU_LY → DA_HOAN_TAT; ghiChu is optional. */
    public void capNhatTrangThai(int id, String trangThai, String ghiChu) throws Exception {
        ApiClient.goi(context, api.capNhatSuCo(id, ApiResponse.body("trangThai", trangThai, "ghiChu", ghiChu)));
    }

    /** POST /api/nguoi-dung with role KY_THUAT; returns the new account's id. */
    public int taoTaiKhoanKyThuat(String email, String matKhau, String hoTen, String sdt) throws Exception {
        NguoiDung user = ApiClient.goi(context, api.taoNguoiDung(ApiResponse.body(
                "email", email, "matKhau", matKhau, "hoTen", hoTen, "sdt", sdt, "vaiTro", Session.KY_THUAT))).duLieu;
        return user.id;
    }
}
