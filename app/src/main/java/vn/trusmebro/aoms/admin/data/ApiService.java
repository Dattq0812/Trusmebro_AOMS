package vn.trusmebro.aoms.admin.data;

import java.util.List;
import java.util.Map;

import retrofit2.Call;
import retrofit2.http.Body;
import retrofit2.http.DELETE;
import retrofit2.http.GET;
import retrofit2.http.PATCH;
import retrofit2.http.POST;
import retrofit2.http.Path;
import retrofit2.http.Query;
import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.HoaDon;
import vn.trusmebro.aoms.admin.model.KhoanPhi;
import vn.trusmebro.aoms.admin.model.NguoiDung;
import vn.trusmebro.aoms.admin.model.ThanhToan;

/** Every backend route the admin app uses (backend branch: src/routes/*.js). */
public interface ApiService {
    @POST("api/auth/dang-nhap")
    Call<ApiResponse.DangNhap> dangNhap(@Body Map<String, Object> body);

    @POST("api/nguoi-dung")
    Call<ApiResponse<NguoiDung>> taoNguoiDung(@Body Map<String, Object> body);

    @GET("api/can-ho")
    Call<ApiResponse<List<CanHo>>> danhSachCanHo();

    @GET("api/can-ho/{id}")
    Call<ApiResponse<CanHo>> chiTietCanHo(@Path("id") int id);

    @POST("api/can-ho/{id}/cu-dan")
    Call<ApiResponse<Object>> ganCuDan(@Path("id") int canHoId, @Body Map<String, Object> body);

    @DELETE("api/can-ho/{id}/cu-dan/{nguoiDungId}")
    Call<Void> huyGanCuDan(@Path("id") int canHoId, @Path("nguoiDungId") int nguoiDungId);

    @GET("api/khoan-phi")
    Call<ApiResponse<List<KhoanPhi>>> khoanPhi();

    @POST("api/khoan-phi")
    Call<ApiResponse<KhoanPhi>> taoKhoanPhi(@Body Map<String, Object> body);

    @PATCH("api/khoan-phi/{id}")
    Call<ApiResponse<KhoanPhi>> suaKhoanPhi(@Path("id") int id, @Body Map<String, Object> body);

    /** thang = null lists every month. */
    @GET("api/hoa-don")
    Call<ApiResponse<List<HoaDon>>> hoaDon(@Query("thang") String thang);

    @POST("api/hoa-don/phat-hanh")
    Call<ApiResponse<ApiResponse.PhatHanh>> phatHanh(@Body Map<String, Object> body);

    /** trangThai = null lists every payment. */
    @GET("api/thanh-toan")
    Call<ApiResponse<List<ThanhToan>>> thanhToan(@Query("trangThai") String trangThai);

    @PATCH("api/thanh-toan/{id}/duyet")
    Call<ApiResponse<Object>> duyetThanhToan(@Path("id") int id);

    @PATCH("api/thanh-toan/{id}/tu-choi")
    Call<ApiResponse<Object>> tuChoiThanhToan(@Path("id") int id);

    /** Unpaid invoices; trangThai is QUA_HAN when past the due date. */
    @GET("api/cong-no")
    Call<ApiResponse<List<HoaDon>>> congNo();
}
