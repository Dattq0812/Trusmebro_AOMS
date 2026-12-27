package vn.trusmebro.aoms.admin.model;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNull;

import org.junit.Test;

/** Which button each role gets per status; must match the checks in backend src/routes/incidents.js. */
public class SuCoTest {
    @Test
    public void buocTheoTrangThai() {
        int[] buoc = {0, 1, 2, 3, 3}; // a closed incident stays on the last step
        for (int i = 0; i < buoc.length; i++) {
            assertEquals(buoc[i], SuCo.buoc(SuCo.TRANG_THAI[i]));
        }
        assertEquals(0, SuCo.buoc("LA"));
    }

    @Test
    public void quanLyTiepNhanRoiPhanCong() {
        assertEquals(SuCo.HanhDong.TIEP_NHAN, SuCo.hanhDong("QUAN_LY", SuCo.MOI));
        assertEquals(SuCo.HanhDong.PHAN_CONG, SuCo.hanhDong("QUAN_LY", SuCo.DA_TIEP_NHAN));
        assertEquals(SuCo.HanhDong.PHAN_CONG, SuCo.hanhDong("QUAN_LY", SuCo.DANG_XU_LY));
        assertNull(SuCo.hanhDong("QUAN_LY", SuCo.DA_HOAN_TAT));
        assertNull(SuCo.hanhDong("QUAN_LY", SuCo.DA_DONG));
    }

    @Test
    public void kyThuatBatDauRoiHoanTat() {
        assertNull(SuCo.hanhDong("KY_THUAT", SuCo.MOI));
        assertEquals(SuCo.HanhDong.BAT_DAU, SuCo.hanhDong("KY_THUAT", SuCo.DA_TIEP_NHAN));
        assertEquals(SuCo.HanhDong.HOAN_TAT, SuCo.hanhDong("KY_THUAT", SuCo.DANG_XU_LY));
        assertNull(SuCo.hanhDong("KY_THUAT", SuCo.DA_HOAN_TAT));
    }

    @Test
    public void cuDanKhongCoNutNaoTrongAppAdmin() {
        for (String trangThai : SuCo.TRANG_THAI) {
            assertNull(SuCo.hanhDong("CU_DAN", trangThai));
        }
    }
}
