package vn.trusmebro.aoms.admin.model;

import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import org.junit.Test;

public class ThanhToanTest {
    private static boolean choXuLy(String trangThai) {
        ThanhToan tt = new ThanhToan();
        tt.trangThai = trangThai;
        return tt.choXuLy();
    }

    @Test
    public void tienMatChoXacNhanCungCanDuyet() {
        assertTrue(choXuLy("CHO_DUYET"));
        assertTrue(choXuLy("CHO_XAC_NHAN"));
        assertFalse(choXuLy("DA_DUYET"));
        assertFalse(choXuLy("TU_CHOI"));
        assertFalse(choXuLy("THAT_BAI"));
    }
}
