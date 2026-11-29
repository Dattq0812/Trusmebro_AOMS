package vn.trusmebro.aoms.admin.data;

import android.content.Context;

import java.util.List;

import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.NguoiDung;

/** Apartments and their residents (backend src/routes/apartments.js, users.js). */
public final class ApartmentRepository {
    private final Context context;
    private final ApiService api;

    public ApartmentRepository(Context context) {
        this.context = context.getApplicationContext();
        this.api = ApiClient.get(this.context);
    }

    public List<CanHo> danhSach() throws Exception {
        return ApiClient.goi(context, api.danhSachCanHo()).duLieu;
    }

    public CanHo chiTiet(int id) throws Exception {
        return ApiClient.goi(context, api.chiTietCanHo(id)).duLieu;
    }

    /** POST /api/nguoi-dung with role CU_DAN; returns the new user's id. */
    public int taoTaiKhoanCuDan(String email, String matKhau, String hoTen, String sdt) throws Exception {
        NguoiDung user = ApiClient.goi(context, api.taoNguoiDung(ApiResponse.body(
                "email", email, "matKhau", matKhau, "hoTen", hoTen, "sdt", sdt, "vaiTro", "CU_DAN"))).duLieu;
        return user.id;
    }

    public void ganCuDan(int canHoId, int nguoiDungId, String vaiTroCuDan, String batDau, String ketThuc) throws Exception {
        ApiClient.goi(context, api.ganCuDan(canHoId, ApiResponse.body(
                "nguoiDungId", nguoiDungId, "vaiTroCuDan", vaiTroCuDan, "batDau", batDau, "ketThuc", ketThuc)));
    }

    /** Soft delete on the backend: sets ket_thuc = today. */
    public void huyGanCuDan(int canHoId, int nguoiDungId) throws Exception {
        ApiClient.goi(context, api.huyGanCuDan(canHoId, nguoiDungId));
    }
}
