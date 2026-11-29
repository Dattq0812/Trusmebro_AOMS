package vn.trusmebro.aoms.admin.billing;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertNull;

import org.junit.Test;

public class KiemTraTest {
    @Test
    public void donGiaHopLe() {
        assertNull(KiemTra.donGia("7000"));
        assertNull(KiemTra.donGia(" 7000.50 "));
        assertNull(KiemTra.donGia("1500.00"));
    }

    @Test
    public void donGiaKhongHopLe() {
        assertEquals("Nhập đơn giá", KiemTra.donGia(" "));
        assertEquals("Đơn giá phải là số", KiemTra.donGia("7.000.000"));
        assertEquals("Đơn giá phải lớn hơn 0", KiemTra.donGia("0"));
        assertEquals("Đơn giá phải lớn hơn 0", KiemTra.donGia("-5"));
        assertEquals("Tối đa 2 chữ số thập phân", KiemTra.donGia("1.005"));
        assertEquals("Đơn giá quá lớn", KiemTra.donGia("10000000000000"));
    }

    @Test
    public void batBuocVaDoDai() {
        assertNotNull(KiemTra.batBuoc("  ", "Tên", 100));
        assertNotNull(KiemTra.batBuoc("x".repeat(101), "Tên", 100));
        assertNull(KiemTra.batBuoc("Phí quản lý", "Tên", 100));
    }

    @Test
    public void emailSdtMatKhau() {
        assertNull(KiemTra.email("a@b.vn"));
        assertNotNull(KiemTra.email("a@b"));
        assertNull(KiemTra.sdt(""));
        assertNull(KiemTra.sdt("0900000001"));
        assertNotNull(KiemTra.sdt("09ab"));
        assertNotNull(KiemTra.matKhau("1234567"));
        assertNull(KiemTra.matKhau("12345678"));
    }

    @Test
    public void ngayKetThucSauNgayBatDau() {
        assertNull(KiemTra.ngayKetThuc("2026-11-01", ""));
        assertNull(KiemTra.ngayKetThuc("2026-11-01", "2026-11-01"));
        assertNotNull(KiemTra.ngayKetThuc("2026-11-01", "2026-10-31"));
    }

    @Test
    public void idDuong() {
        assertNull(KiemTra.idDuong("12"));
        assertNotNull(KiemTra.idDuong("0"));
        assertNotNull(KiemTra.idDuong("abc"));
    }
}
