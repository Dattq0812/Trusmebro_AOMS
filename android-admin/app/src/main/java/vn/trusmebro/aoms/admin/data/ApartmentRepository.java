package vn.trusmebro.aoms.admin.data;

import android.content.Context;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;

import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.NguoiDung;
import vn.trusmebro.aoms.admin.model.ToaNha;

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

    /** A server without /api/toa-nha answers 404: use the buildings seen in the apartment list instead. */
    public List<ToaNha> toaNha() throws Exception {
        try {
            return ApiClient.goi(context, api.toaNha()).duLieu;
        } catch (ApiException e) {
            if (e.status != 404) {
                throw e;
            }
            return new ArrayList<>(ToaNha.tuCanHo(danhSach()).values());
        }
    }

    public ToaNha taoToaNha(String ten, String diaChi) throws Exception {
        return ApiClient.goi(context, api.taoToaNha(ApiResponse.body("ten", ten, "diaChi", diaChi))).duLieu;
    }

    public ToaNha suaToaNha(int id, String ten, String diaChi) throws Exception {
        return ApiClient.goi(context, api.suaToaNha(id, ApiResponse.body("ten", ten, "diaChi", diaChi))).duLieu;
    }

    public CanHo taoCanHo(int toaNhaId, String maCanHo, int tang, BigDecimal dienTich) throws Exception {
        return ApiClient.goi(context, api.taoCanHo(ApiResponse.body(
                "toaNhaId", toaNhaId, "maCanHo", maCanHo, "tang", tang, "dienTich", dienTich))).duLieu;
    }

    /** Area only affects later invoices. */
    public CanHo suaCanHo(int id, int toaNhaId, String maCanHo, int tang, BigDecimal dienTich) throws Exception {
        return ApiClient.goi(context, api.suaCanHo(id, ApiResponse.body(
                "toaNhaId", toaNhaId, "maCanHo", maCanHo, "tang", tang, "dienTich", dienTich))).duLieu;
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
