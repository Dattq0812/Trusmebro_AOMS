package vn.trusmebro.aoms.admin.model;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

/** GET /api/su-co and /api/su-co/:id (backend Phase 4: src/routes/incidents.js). */
public class SuCo {
    public static final String MOI = "MOI";
    public static final String DA_TIEP_NHAN = "DA_TIEP_NHAN";
    public static final String DANG_XU_LY = "DANG_XU_LY";
    public static final String DA_HOAN_TAT = "DA_HOAN_TAT";
    public static final String DA_DONG = "DA_DONG";
    public static final String[] TRANG_THAI = {MOI, DA_TIEP_NHAN, DANG_XU_LY, DA_HOAN_TAT, DA_DONG};

    /** The single next step a role can take; mirrors the checks in incidents.js. */
    public enum HanhDong { TIEP_NHAN, PHAN_CONG, BAT_DAU, HOAN_TAT }

    public int id;
    public String nguoiTao;
    public int canHoId;
    public String maCanHo;
    public String tenToaNha;
    public String tieuDe;
    public String moTa;
    public String danhMuc;
    /** CAN_HO, HANH_LANG, HAM_XE or KHAC; null from a server without migration 015. */
    public String viTri;
    /** Path of the resident's photo, or null. */
    public String anhUrl;
    public String trangThai;
    public String taoLuc;
    public String capNhatLuc;
    public String hoanTatLuc;
    public Integer nhanVienId;
    public String tenNhanVien;
    /** Only filled by GET /api/su-co/:id. */
    public List<LichSu> lichSu = new ArrayList<>();
    public DanhGia danhGia;

    public static class LichSu {
        public String nguoiDung;
        /** TAO_MOI, TIEP_NHAN, PHAN_CONG, CAP_NHAT_TRANG_THAI, DANH_GIA */
        public String hanhDong;
        public String trangThaiCu;
        public String trangThaiMoi;
        public String ghiChu;
        public String taoLuc;
    }

    public static class DanhGia {
        public int diem;
        public String nhanXet;
    }

    /**
     * Manager: accept a new incident, then assign (or reassign) it while it is open.
     * Technician (only sees incidents assigned to them): start, then finish.
     * Returns null when the role has nothing to do in this state.
     */
    public static HanhDong hanhDong(String vaiTro, String trangThai) {
        if ("QUAN_LY".equals(vaiTro)) {
            if (MOI.equals(trangThai)) return HanhDong.TIEP_NHAN;
            if (DA_TIEP_NHAN.equals(trangThai) || DANG_XU_LY.equals(trangThai)) return HanhDong.PHAN_CONG;
        } else if ("KY_THUAT".equals(vaiTro)) {
            if (DA_TIEP_NHAN.equals(trangThai)) return HanhDong.BAT_DAU;
            if (DANG_XU_LY.equals(trangThai)) return HanhDong.HOAN_TAT;
        }
        return null;
    }

    /** Furthest tracker step reached, 0-3: reported, accepted, in progress, finished. A closed incident is finished. */
    public static int buoc(String trangThai) {
        return Math.min(3, Math.max(0, Arrays.asList(TRANG_THAI).indexOf(trangThai)));
    }

    public static String nhanViTri(String viTri) {
        if (viTri == null) return null;
        switch (viTri) {
            case "CAN_HO":
                return "Trong căn hộ";
            case "HANH_LANG":
                return "Hành lang";
            case "HAM_XE":
                return "Hầm xe";
            default:
                return "Nơi khác";
        }
    }

    public static String nhanTrangThai(String trangThai) {
        if (MOI.equals(trangThai)) return "Mới";
        if (DA_TIEP_NHAN.equals(trangThai)) return "Đã tiếp nhận";
        if (DANG_XU_LY.equals(trangThai)) return "Đang xử lý";
        if (DA_HOAN_TAT.equals(trangThai)) return "Đã hoàn tất";
        if (DA_DONG.equals(trangThai)) return "Đã đóng";
        return trangThai == null ? "" : trangThai;
    }

    public static String nhanHanhDong(String hanhDong) {
        if ("TAO_MOI".equals(hanhDong)) return "Cư dân báo sự cố";
        if ("TIEP_NHAN".equals(hanhDong)) return "Ban quản lý tiếp nhận";
        if ("PHAN_CONG".equals(hanhDong)) return "Phân công kỹ thuật";
        if ("CAP_NHAT_TRANG_THAI".equals(hanhDong)) return "Cập nhật trạng thái";
        if ("DANH_GIA".equals(hanhDong)) return "Cư dân đánh giá";
        return hanhDong;
    }
}
