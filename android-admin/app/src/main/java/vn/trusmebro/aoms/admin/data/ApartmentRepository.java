package vn.trusmebro.aoms.admin.data;

import android.content.Context;

import java.math.BigDecimal;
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

    /** PATCH /api/can-ho/:id; pass null for a field to leave it unchanged. Area only affects later invoices. */
    public CanHo suaCanHo(int id, String maCanHo, BigDecimal dienTich, Integer toaNhaId) throws Exception {
        return ApiClient.goi(context, api.suaCanHo(id, ApiResponse.body(
                "maCanHo", maCanHo, "dienTich", dienTich, "toaNhaId", toaNhaId))).duLieu;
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
