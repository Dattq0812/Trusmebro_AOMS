package vn.trusmebro.aoms.admin.model;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertNull;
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

    @Test
    public void sapHetHanTrong30Ngay() {
        String homNay = "2026-12-28";
        HopDong hd = new HopDong();
        hd.trangThai = HopDong.DA_KY;
        assertNull(hd.conNgay(homNay)); // open-ended
        assertFalse(hd.sapHetHan(homNay));

        hd.ngayKetThuc = "2026-12-28";
        assertTrue(hd.sapHetHan(homNay));
        hd.ngayKetThuc = "2027-01-27";
        assertEquals(30, (int) hd.conNgay(homNay));
        assertTrue(hd.sapHetHan(homNay));
        hd.ngayKetThuc = "2027-01-28";
        assertFalse(hd.sapHetHan(homNay));
        hd.ngayKetThuc = "2026-12-27";
        assertEquals(-1, (int) hd.conNgay(homNay));
        assertFalse(hd.sapHetHan(homNay));

        hd.ngayKetThuc = "2027-01-10";
        hd.trangThai = HopDong.NHAP;
        assertFalse(hd.sapHetHan(homNay));
        hd.trangThai = HopDong.DA_CHAM_DUT;
        assertFalse(hd.sapHetHan(homNay));
    }
}
