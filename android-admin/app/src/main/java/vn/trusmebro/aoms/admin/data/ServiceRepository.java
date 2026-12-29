package vn.trusmebro.aoms.admin.data;

import android.content.Context;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Date;
import java.util.List;
import java.util.Locale;
import java.util.TimeZone;

import vn.trusmebro.aoms.admin.model.DangKy;
import vn.trusmebro.aoms.admin.model.DatTienIch;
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

    /** A paused facility (dangHoatDong = false) takes no new bookings; the ones already made stay. */
    public void suaTienIch(int id, String ten, String moTa, int sucChua, boolean dangHoatDong) throws Exception {
        ApiClient.goi(context, api.suaTienIch(id, ApiResponse.body(
                "ten", ten, "moTa", moTa, "sucChua", sucChua, "dangHoatDong", dangHoatDong)));
    }

    /** Bookings whose slot has not started (the only ones that can be cancelled), soonest first. */
    public List<DatTienIch> luotDatSapToi() throws Exception {
        List<DatTienIch> result = new ArrayList<>();
        SimpleDateFormat utc = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss", Locale.US);
        utc.setTimeZone(TimeZone.getTimeZone("UTC"));
        String bayGio = utc.format(new Date()); // same layout as batDau, so the text compares in time order
        for (DatTienIch dat : ApiClient.goi(context, api.datTienIch()).duLieu) {
            if (dat.batDau.compareTo(bayGio) > 0) {
                result.add(dat);
            }
        }
        Collections.sort(result, (a, b) -> a.batDau.compareTo(b.batDau));
        return result;
    }

    public void huyLuotDat(int id) throws Exception {
        ApiClient.goi(context, api.huyDatTienIch(id));
    }

    /** trangThai: DA_VAO when the visitor arrives, then DA_RA when they leave. */
    public void trangThaiKhach(int id, String trangThai) throws Exception {
        ApiClient.goi(context, api.trangThaiKhach(id, ApiResponse.body("trangThai", trangThai)));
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
