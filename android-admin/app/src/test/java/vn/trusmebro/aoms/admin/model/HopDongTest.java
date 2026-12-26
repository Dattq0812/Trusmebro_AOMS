package vn.trusmebro.aoms.admin.model;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import org.junit.Test;

public class HopDongTest {
    @Test
    public void buocTiepTheo() {
        HopDong hd = new HopDong();
        hd.trangThai = HopDong.NHAP;
        assertEquals(HopDong.Buoc.DINH_KEM_PDF, hd.buoc());
        assertFalse(hd.thayDuocPdf());

        hd.pdfTaiLenLuc = "2026-12-27T00:00:00.000Z";
        assertEquals(HopDong.Buoc.CHO_XAC_NHAN, hd.buoc());
        assertTrue(hd.thayDuocPdf());

        hd.chuSoHuuXacNhanLuc = "2026-12-27T01:00:00.000Z";
        assertEquals(HopDong.Buoc.CHO_XAC_NHAN, hd.buoc());
        assertFalse(hd.thayDuocPdf());

        hd.nguoiThueXacNhanLuc = "2026-12-27T02:00:00.000Z";
        assertEquals(HopDong.Buoc.KY, hd.buoc());

        hd.trangThai = HopDong.DA_KY;
        assertEquals(HopDong.Buoc.CHAM_DUT, hd.buoc());
        hd.trangThai = "DA_CHAM_DUT";
        assertEquals(HopDong.Buoc.XONG, hd.buoc());
    }
}
