package vn.trusmebro.aoms.admin.model;

import java.math.BigDecimal;

import vn.trusmebro.aoms.admin.billing.Thang;

/** GET /api/hop-dong(/:id): a lease between an apartment's owner and its tenant. */
public class HopDong {
    public static final String NHAP = "NHAP";
    public static final String DA_KY = "DA_KY";
    public static final String DA_CHAM_DUT = "DA_CHAM_DUT";
    /** A signed lease ending within this many days counts as about to end. */
    public static final int SAP_HET_HAN_NGAY = 30;

    /** The one thing the manager can do next; CHO_XAC_NHAN means waiting for the owner and the tenant. */
    public enum Buoc { DINH_KEM_PDF, CHO_XAC_NHAN, KY, CHAM_DUT, XONG }

    public int id;
    public String maHopDong;
    public String maCanHo;
    public String tenToaNha;
    public String tenChuSoHuu;
    public String tenNguoiThue;
    public String ngayBatDau;
    public String ngayKetThuc;
    public BigDecimal tienThue;
    public BigDecimal tienDatCoc = BigDecimal.ZERO;
    public String dieuKhoan;
    public int ngayPhatHanh;
    public int ngayDenHan;
    /** NHAP, DA_KY or DA_CHAM_DUT */
    public String trangThai;
    public String lyDoChamDut;
    /** Null until a PDF is attached. */
    public String pdfTaiLenLuc;
    public String chuSoHuuXacNhanLuc;
    public String nguoiThueXacNhanLuc;

    public Buoc buoc() {
        if (DA_KY.equals(trangThai)) {
            return Buoc.CHAM_DUT;
        }
        if (!NHAP.equals(trangThai)) {
            return Buoc.XONG;
        }
        if (pdfTaiLenLuc == null) {
            return Buoc.DINH_KEM_PDF;
        }
        return chuSoHuuXacNhanLuc != null && nguoiThueXacNhanLuc != null ? Buoc.KY : Buoc.CHO_XAC_NHAN;
    }

    /** Days until a signed lease's last day: 0 on that day, negative after it. Null when not signed or open-ended. */
    public Integer conNgay(String homNayIso) {
        if (!DA_KY.equals(trangThai) || ngayKetThuc == null) {
            return null;
        }
        return Thang.soNgay(homNayIso, Thang.ngay(ngayKetThuc));
    }

    public boolean sapHetHan(String homNayIso) {
        Integer con = conNgay(homNayIso);
        return con != null && con >= 0 && con <= SAP_HET_HAN_NGAY;
    }

    /** The backend refuses a new PDF once either side has confirmed the current one. */
    public boolean thayDuocPdf() {
        return buoc() == Buoc.CHO_XAC_NHAN && chuSoHuuXacNhanLuc == null && nguoiThueXacNhanLuc == null;
    }
}
