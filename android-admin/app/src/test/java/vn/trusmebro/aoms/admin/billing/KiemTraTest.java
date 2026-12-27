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
    public void diaChiMayChu() {
        assertNull(KiemTra.diaChiMayChu("http://10.0.2.2:3000", true));
        assertNull(KiemTra.diaChiMayChu(" https://trusmebro-aoms-backend.onrender.com/ ", false));
        assertNull(KiemTra.diaChiMayChu("http://192.168.1.5:3000", true));
        assertEquals("Nhập địa chỉ máy chủ", KiemTra.diaChiMayChu(" ", true));
        assertEquals("Bắt đầu bằng http:// hoặc https://", KiemTra.diaChiMayChu("10.0.2.2:3000", true));
        assertEquals("Bắt đầu bằng http:// hoặc https://", KiemTra.diaChiMayChu("ftp://host", true));
        assertEquals("Địa chỉ không hợp lệ", KiemTra.diaChiMayChu("http://có dấu cách", true));
        assertEquals("Không kèm ? hoặc #", KiemTra.diaChiMayChu("http://host:3000?a=1", true));
        assertEquals("Bản phát hành chỉ dùng https://", KiemTra.diaChiMayChu("http://10.0.2.2:3000", false));
    }

    @Test
    public void dienTichCanHo() {
        assertNull(KiemTra.dienTich("65.5"));
        assertNull(KiemTra.dienTich(" 120 "));
        assertEquals("Nhập diện tích", KiemTra.dienTich(""));
        assertEquals("Diện tích phải là số, ví dụ 65.5", KiemTra.dienTich("65,5"));
        assertEquals("Diện tích phải lớn hơn 0", KiemTra.dienTich("0"));
        assertEquals("Tối đa 2 chữ số thập phân", KiemTra.dienTich("65.555"));
        assertEquals("Diện tích quá lớn", KiemTra.dienTich("100000000"));
    }

    @Test
    public void sucChuaTrongGioiHanTienIch() {
        assertNull(KiemTra.sucChua("10", 10));
        assertNull(KiemTra.sucChua(" 1 ", 10));
        assertEquals("Tối đa 10 người", KiemTra.sucChua("11", 10));
        assertEquals("Sức chứa phải lớn hơn 0", KiemTra.sucChua("0", 10));
        assertEquals("Sức chứa phải là số nguyên", KiemTra.sucChua("2.5", 10));
        assertEquals("Sức chứa phải là số nguyên", KiemTra.sucChua("", 10));
    }

    @Test
    public void khungGioPhaiOTuongLaiVaKetThucSauBatDau() {
        long now = 1_000_000L;
        assertNull(KiemTra.khungGio(now + 60_000, now + 120_000, now));
        assertEquals("Khung giờ phải bắt đầu trong tương lai", KiemTra.khungGio(now, now + 60_000, now));
        assertEquals("Giờ kết thúc phải sau giờ bắt đầu", KiemTra.khungGio(now + 60_000, now + 60_000, now));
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
    public void tienThueVaNgayHopDong() {
        assertNull(KiemTra.soTien("8500000", "tiền thuê"));
        assertEquals("Nhập tiền thuê", KiemTra.soTien("", "tiền thuê"));
        assertEquals("Tiền thuê phải lớn hơn 0", KiemTra.soTien("0", "tiền thuê"));
        assertNull(KiemTra.ngayTrongThang("1"));
        assertNull(KiemTra.ngayTrongThang("28"));
        assertNotNull(KiemTra.ngayTrongThang("0"));
        assertNotNull(KiemTra.ngayTrongThang("29"));
        assertNotNull(KiemTra.ngayTrongThang(""));
    }

    @Test
    public void idDuong() {
        assertNull(KiemTra.idDuong("12"));
        assertNotNull(KiemTra.idDuong("0"));
        assertNotNull(KiemTra.idDuong("abc"));
    }

    @Test
    public void soDuongGiongBackend() {
        assertNull(KiemTra.soDuong("2.5", "số lượng", 9999));
        assertNull(KiemTra.soDuong("9999", "số lượng", 9999));
        assertNotNull(KiemTra.soDuong("9999.01", "số lượng", 9999));
        assertNotNull(KiemTra.soDuong("0", "số lượng", 9999));
        assertNotNull(KiemTra.soDuong("1.005", "số lượng", 9999));
        assertNotNull(KiemTra.soDuong("", "số lượng", 9999));
        assertNotNull(KiemTra.soDuong("abc", "số lượng", 9999));
    }

    @Test
    public void tangTuKhongDenHaiTram() {
        assertNull(KiemTra.tang("0"));
        assertNull(KiemTra.tang(" 200 "));
        assertNotNull(KiemTra.tang("201"));
        assertNotNull(KiemTra.tang("-1"));
        assertNotNull(KiemTra.tang(""));
    }

    @Test
    public void soLuongPhiNhanSoKhong() {
        assertNull(KiemTra.soLuongPhi("0"));
        assertNull(KiemTra.soLuongPhi("12.50"));
        assertNotNull(KiemTra.soLuongPhi("12.345"));
        assertNotNull(KiemTra.soLuongPhi("-1"));
        assertNotNull(KiemTra.soLuongPhi("1000000.01"));
        assertNotNull(KiemTra.soLuongPhi(""));
    }
}
