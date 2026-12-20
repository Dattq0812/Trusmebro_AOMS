package vn.trusmebro.aoms.admin.ui;

import static org.junit.Assert.assertEquals;

import org.junit.Test;

/** Avatar letter: Vietnamese given name is the last word. */
public class ChuCaiDauTest {
    @Test
    public void layChuDauCuaTenGoi() {
        assertEquals("N", HomeFragment.chuCaiDau("Lê Nguyễn Hoàng Nam"));
        assertEquals("M", HomeFragment.chuCaiDau("Quản lý mẫu"));
        assertEquals("Đ", HomeFragment.chuCaiDau("  trần đức  "));
    }

    @Test
    public void tenRongThiDauHoi() {
        assertEquals("?", HomeFragment.chuCaiDau(""));
        assertEquals("?", HomeFragment.chuCaiDau(null));
    }
}
