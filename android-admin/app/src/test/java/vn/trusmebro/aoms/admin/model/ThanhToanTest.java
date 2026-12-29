package vn.trusmebro.aoms.admin.model;

import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import org.junit.Test;

public class ThanhToanTest {
    private static boolean choXuLy(String phuongThuc, String trangThai) {
        ThanhToan tt = new ThanhToan();
        tt.phuongThuc = phuongThuc;
        tt.trangThai = trangThai;
        return tt.choXuLy();
    }

    @Test
    public void tienMatChoXacNhanCungCanDuyet() {
        assertTrue(choXuLy("TIEN_MAT", "CHO_DUYET"));
        assertTrue(choXuLy("TIEN_MAT", "CHO_XAC_NHAN"));
        assertFalse(choXuLy("TIEN_MAT", "DA_DUYET"));
        assertFalse(choXuLy("TIEN_MAT", "TU_CHOI"));
        assertFalse(choXuLy("TIEN_MAT", "THAT_BAI"));
    }

    @Test
    public void chuyenKhoanKhongChoQuanLyDuyet() {
        assertFalse(choXuLy("CHUYEN_KHOAN", "CHO_DUYET"));
        assertFalse(choXuLy("CHUYEN_KHOAN", "CHO_XAC_NHAN"));
        assertFalse(choXuLy(null, "CHO_XAC_NHAN"));
    }
}
