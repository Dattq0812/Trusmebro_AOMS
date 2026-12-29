package vn.trusmebro.aoms.admin.data;

import java.util.List;
import java.util.Map;

import okhttp3.RequestBody;
import okhttp3.ResponseBody;
import retrofit2.Call;
import retrofit2.http.Body;
import retrofit2.http.DELETE;
import retrofit2.http.GET;
import retrofit2.http.PATCH;
import retrofit2.http.POST;
import retrofit2.http.PUT;
import retrofit2.http.Path;
import retrofit2.http.Query;
import retrofit2.http.Url;
import vn.trusmebro.aoms.admin.model.BaoCaoDong;
import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.DangKy;
import vn.trusmebro.aoms.admin.model.DatTienIch;
import vn.trusmebro.aoms.admin.model.HoaDon;
import vn.trusmebro.aoms.admin.model.HopDong;
import vn.trusmebro.aoms.admin.model.KhoanPhi;
import vn.trusmebro.aoms.admin.model.NguoiDung;
import vn.trusmebro.aoms.admin.model.SoLuongPhi;
import vn.trusmebro.aoms.admin.model.SuCo;
import vn.trusmebro.aoms.admin.model.ThanhToan;
import vn.trusmebro.aoms.admin.model.ThongBao;
import vn.trusmebro.aoms.admin.model.TienIch;
import vn.trusmebro.aoms.admin.model.ToaNha;

/** Every backend route the admin app uses (backend branch: src/routes/*.js). */
public interface ApiService {
    @POST("api/auth/dang-nhap")
    Call<ApiResponse.DangNhap> dangNhap(@Body Map<String, Object> body);

    @POST("api/nguoi-dung")
    Call<ApiResponse<NguoiDung>> taoNguoiDung(@Body Map<String, Object> body);

    /** path: "/api/su-co/5/anh" or "/api/thanh-toan/7/anh-bien-lai", as the backend sent it. */
    @GET
    Call<ResponseBody> anh(@Url String path);

    @GET("api/toa-nha")
    Call<ApiResponse<List<ToaNha>>> toaNha();

    @POST("api/toa-nha")
    Call<ApiResponse<ToaNha>> taoToaNha(@Body Map<String, Object> body);

    @PATCH("api/toa-nha/{id}")
    Call<ApiResponse<ToaNha>> suaToaNha(@Path("id") int id, @Body Map<String, Object> body);

    @GET("api/can-ho")
    Call<ApiResponse<List<CanHo>>> danhSachCanHo();

    @GET("api/can-ho/{id}")
    Call<ApiResponse<CanHo>> chiTietCanHo(@Path("id") int id);

    @POST("api/can-ho")
    Call<ApiResponse<CanHo>> taoCanHo(@Body Map<String, Object> body);

    /** Only the fields present in the body change. */
    @PATCH("api/can-ho/{id}")
    Call<ApiResponse<CanHo>> suaCanHo(@Path("id") int id, @Body Map<String, Object> body);

    @POST("api/can-ho/{id}/cu-dan")
    Call<ApiResponse<Object>> ganCuDan(@Path("id") int canHoId, @Body Map<String, Object> body);

    @DELETE("api/can-ho/{id}/cu-dan/{nguoiDungId}")
    Call<Void> huyGanCuDan(@Path("id") int canHoId, @Path("nguoiDungId") int nguoiDungId);

    // --- Leases: draft → PDF → both sides confirm (resident app) → signed → ended ---

    @GET("api/hop-dong")
    Call<ApiResponse<List<HopDong>>> hopDong(@Query("canHoId") Integer canHoId);

    @GET("api/hop-dong/{id}")
    Call<ApiResponse<HopDong>> chiTietHopDong(@Path("id") int id);

    @POST("api/hop-dong")
    Call<ApiResponse<HopDong>> taoHopDong(@Body Map<String, Object> body);

    /** The body is the raw PDF, not multipart. */
    @PUT("api/hop-dong/{id}/tai-lieu")
    Call<ApiResponse<Object>> dinhKemHopDong(@Path("id") int id, @Body RequestBody pdf);

    @POST("api/hop-dong/{id}/ky")
    Call<ApiResponse<Object>> kyHopDong(@Path("id") int id);

    @POST("api/hop-dong/{id}/cham-dut")
    Call<ApiResponse<Object>> chamDutHopDong(@Path("id") int id, @Body Map<String, Object> body);

    @GET("api/khoan-phi")
    Call<ApiResponse<List<KhoanPhi>>> khoanPhi();

    @POST("api/khoan-phi")
    Call<ApiResponse<KhoanPhi>> taoKhoanPhi(@Body Map<String, Object> body);

    @PATCH("api/khoan-phi/{id}")
    Call<ApiResponse<KhoanPhi>> suaKhoanPhi(@Path("id") int id, @Body Map<String, Object> body);

    @GET("api/khoan-phi/{id}/so-luong")
    Call<ApiResponse<List<SoLuongPhi>>> soLuongPhi(@Path("id") int id, @Query("thang") String thang);

    @PUT("api/khoan-phi/{id}/so-luong")
    Call<ApiResponse<List<SoLuongPhi>>> luuSoLuongPhi(@Path("id") int id, @Body Map<String, Object> body);

    /** thang = null lists every month. */
    @GET("api/hoa-don")
    Call<ApiResponse<List<HoaDon>>> hoaDon(@Query("thang") String thang);

    /** One invoice with its fee lines. */
    @GET("api/hoa-don/{id}")
    Call<ApiResponse<HoaDon>> chiTietHoaDon(@Path("id") int id);

    /** Adds a fee to one unpaid, not overdue invoice; the backend recomputes the total. */
    @POST("api/hoa-don/{id}/khoan-phat-sinh")
    Call<ApiResponse<Object>> themKhoanPhatSinh(@Path("id") int hoaDonId, @Body Map<String, Object> body);

    @DELETE("api/hoa-don/{id}/khoan-phat-sinh/{khoanId}")
    Call<ApiResponse<Object>> xoaKhoanPhatSinh(@Path("id") int hoaDonId, @Path("khoanId") int khoanId);

    /** 404 until a payment for the invoice is approved. */
    @GET("api/hoa-don/{id}/bien-lai")
    Call<ApiResponse<HoaDon.BienLai>> bienLai(@Path("id") int hoaDonId);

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

    // --- Phase 4: incidents (QUAN_LY sees all, KY_THUAT only those assigned to them) ---

    /** trangThai = null lists every status. */
    @GET("api/su-co")
    Call<ApiResponse<List<SuCo>>> suCo(@Query("trangThai") String trangThai);

    @GET("api/su-co/{id}")
    Call<ApiResponse<SuCo>> chiTietSuCo(@Path("id") int id);

    @PATCH("api/su-co/{id}/tiep-nhan")
    Call<ApiResponse<Object>> tiepNhanSuCo(@Path("id") int id);

    @PATCH("api/su-co/{id}/phan-cong")
    Call<ApiResponse<Object>> phanCongSuCo(@Path("id") int id, @Body Map<String, Object> body);

    /** Technician accounts with their open workload; the backend caps limit at 100. */
    @GET("api/nhan-vien/ky-thuat?limit=100")
    Call<ApiResponse<List<NguoiDung>>> kyThuat();

    @PATCH("api/su-co/{id}/trang-thai")
    Call<ApiResponse<Object>> capNhatSuCo(@Path("id") int id, @Body Map<String, Object> body);

    // --- Phase 5: facilities and registrations ---

    @GET("api/tien-ich")
    Call<ApiResponse<List<TienIch>>> tienIch();

    /** Every booking still held (not cancelled), past slots included. */
    @GET("api/dat-tien-ich?trangThai=DA_DAT")
    Call<ApiResponse<List<DatTienIch>>> datTienIch();

    @POST("api/tien-ich")
    Call<ApiResponse<Object>> taoTienIch(@Body Map<String, Object> body);

    @PATCH("api/tien-ich/{id}")
    Call<ApiResponse<Object>> suaTienIch(@Path("id") int id, @Body Map<String, Object> body);

    @DELETE("api/dat-tien-ich/{id}")
    Call<Void> huyDatTienIch(@Path("id") int id);

    @PATCH("api/khach-tham/{id}/trang-thai")
    Call<ApiResponse<Object>> trangThaiKhach(@Path("id") int id, @Body Map<String, Object> body);

    @POST("api/tien-ich/{id}/khung-gio")
    Call<ApiResponse<Object>> taoKhungGio(@Path("id") int tienIchId, @Body Map<String, Object> body);

    /** loai: "thang-may/dang-ky", "dang-ky-dich-vu" or "khach-tham". */
    @GET("api/{loai}")
    Call<ApiResponse<List<DangKy>>> dangKy(@Path(value = "loai", encoded = true) String loai);

    /** hanhDong: "duyet" or "tu-choi"; only elevator and service registrations are approved. */
    @PATCH("api/{loai}/{id}/{hanhDong}")
    Call<ApiResponse<Object>> quyetDinhDangKy(@Path(value = "loai", encoded = true) String loai,
                                              @Path("id") int id, @Path("hanhDong") String hanhDong);

    // --- Phase 6: notifications and reports ---

    @GET("api/thong-bao")
    Call<ApiResponse<List<ThongBao>>> thongBao();

    @POST("api/thong-bao")
    Call<ApiResponse<ThongBao>> guiThongBao(@Body Map<String, Object> body);

    /** loai: "doanh-thu", "cong-no", "su-co" or "dich-vu"; thang (yyyy-MM) = null for every month. */
    @GET("api/bao-cao/{loai}")
    Call<ApiResponse<List<BaoCaoDong>>> baoCao(@Path("loai") String loai, @Query("thang") String thang);
}
