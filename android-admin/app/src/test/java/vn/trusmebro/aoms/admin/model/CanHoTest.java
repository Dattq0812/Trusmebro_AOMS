package vn.trusmebro.aoms.admin.model;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import org.junit.Test;

import java.math.BigDecimal;
import java.util.Arrays;
import java.util.Collections;

public class CanHoTest {
    private static CanHo canHo() {
        CanHo c = new CanHo(1, 2, "A1-01", "Tòa A1 - Chung cư Bình Minh", new BigDecimal("57.5"));
        c.cuDan.add(cuDan("Trần Đức Anh", "anh@example.com", "0901234567", "CHU_SO_HUU"));
        c.cuDan.add(cuDan("Lê Thị Hoa", "hoa@example.com", null, "NGUOI_THUE"));
        return c;
    }

    private static CanHo.CuDan cuDan(String hoTen, String email, String sdt, String vaiTro) {
        CanHo.CuDan c = new CanHo.CuDan();
        c.hoTen = hoTen;
        c.email = email;
        c.sdt = sdt;
        c.vaiTroCuDan = vaiTro;
        return c;
    }

    @Test
    public void hoTenTachChuSoHuuVaNguoiThue() {
        CanHo c = canHo();
        assertEquals(Collections.singletonList("Trần Đức Anh"), c.hoTen("CHU_SO_HUU"));
        assertEquals(Collections.singletonList("Lê Thị Hoa"), c.hoTen("NGUOI_THUE"));
        assertEquals(Arrays.asList("Trần Đức Anh", "Lê Thị Hoa"), c.hoTen(null));
    }

    @Test
    public void nguoiOHaiCanChiDemMotLan() {
        CanHo a = canHo();
        a.cuDan.get(0).id = 1;
        a.cuDan.get(1).id = 2;
        CanHo b = canHo();
        b.cuDan.get(0).id = 1;
        b.cuDan.get(1).id = 3;
        assertEquals(3, CanHo.soCuDan(Arrays.asList(a, b)));
        assertEquals(0, CanHo.soCuDan(Collections.emptyList()));
    }

    @Test
    public void timKhongPhanBietDauVaHoaThuong() {
        CanHo c = canHo();
        assertTrue(c.khop(""));
        assertTrue(c.khop("  "));
        assertTrue(c.khop("a1-01"));
        assertTrue(c.khop("binh minh"));
        assertTrue(c.khop("duc anh"));
        assertTrue(c.khop("HOA@"));
        assertTrue(c.khop("0901"));
        assertFalse(c.khop("Thảo Điền"));
    }

    @Test
    public void tyLeLapDay() {
        CanHo trong = new CanHo(3, 1, "B1-03", null, BigDecimal.TEN);
        assertTrue(trong.trong());
        assertFalse(canHo().trong());
        assertEquals(1, CanHo.soTrong(Arrays.asList(trong, canHo())));
        assertEquals(50, CanHo.phanTramLapDay(1, 2));
        assertEquals(99, CanHo.phanTramLapDay(1, 1000));
        assertEquals(100, CanHo.phanTramLapDay(0, 3));
        assertEquals(0, CanHo.phanTramLapDay(0, 0));
    }

    @Test
    public void canTrongChiTimTheoMaVaToaNha() {
        CanHo c = new CanHo(3, 1, "B1-03", null, BigDecimal.TEN);
        assertTrue(c.khop("b1"));
        assertFalse(c.khop("hoa"));
        assertTrue(c.hoTen(null).isEmpty());
    }
}
