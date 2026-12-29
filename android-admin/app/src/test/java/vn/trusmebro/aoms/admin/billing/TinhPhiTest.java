package vn.trusmebro.aoms.admin.billing;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import org.junit.Test;

import java.math.BigDecimal;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Map;

import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.KhoanPhi;

public class TinhPhiTest {
    private static final int TOA_A = 1;
    private static final int TOA_B = 2;
    /** A server that cannot store quantities charges 1. */
    private static final Map<Integer, Map<Integer, BigDecimal>> CU = Collections.emptyMap();
    private static final KhoanPhi QUAN_LY = new KhoanPhi(1, TOA_A, "Tòa", "Phí quản lý", KhoanPhi.THEO_M2, new BigDecimal("7000"));
    private static final KhoanPhi VE_SINH = new KhoanPhi(2, TOA_A, "Tòa", "Phí vệ sinh", KhoanPhi.CO_DINH, new BigDecimal("50000"));
    private static final KhoanPhi GUI_XE = new KhoanPhi(3, TOA_A, "Tòa", "Gửi xe", KhoanPhi.THEO_SO_LUONG, new BigDecimal("120000"));
    private static final KhoanPhi TOA_B_QUAN_LY = new KhoanPhi(4, TOA_B, "Tòa", "Phí quản lý B", KhoanPhi.THEO_M2, new BigDecimal("9000"));

    private static CanHo canHo(int toaNhaId, String dienTich) {
        return new CanHo(1, toaNhaId, "X", "Tòa", new BigDecimal(dienTich));
    }

    @Test
    public void theoM2NhanDienTich() {
        assertEquals(new BigDecimal("528500.00"), TinhPhi.thanhTien(QUAN_LY, new BigDecimal("75.50"), "2026-12"));
    }

    @Test
    public void theoSoLuongNhanSoDaNhapCuaCan() {
        List<KhoanPhi> phi = Arrays.asList(VE_SINH, GUI_XE);
        assertEquals(new BigDecimal("290000.00"), TinhPhi.tongTien(phi, canHo(TOA_A, "50"), nhap(new BigDecimal("2")), "2026-12"));
        assertEquals(Collections.emptyList(), TinhPhi.chuaNhap(phi, canHo(TOA_A, "50"), nhap(BigDecimal.ZERO)));
        // Never entered: only the fixed fee is charged and the missing fee is named.
        assertEquals(new BigDecimal("50000.00"), TinhPhi.tongTien(phi, canHo(TOA_A, "50"), nhap(null), "2026-12"));
        assertEquals(Collections.singletonList("Gửi xe"), TinhPhi.chuaNhap(phi, canHo(TOA_A, "50"), nhap(null)));
        // No line at all: the backend skips the apartment.
        assertFalse(TinhPhi.coKhoanPhi(Collections.singletonList(GUI_XE), canHo(TOA_A, "50"), nhap(BigDecimal.ZERO)));
    }

    private static Map<Integer, Map<Integer, BigDecimal>> nhap(BigDecimal guiXe) {
        return Collections.singletonMap(GUI_XE.id, Collections.singletonMap(1, guiXe));
    }

    @Test
    public void lamTronHaiChuSoNhuPostgres() {
        KhoanPhi le = new KhoanPhi(5, TOA_A, "Tòa", "Lẻ", KhoanPhi.THEO_M2, new BigDecimal("7333.333"));
        // 62.35 * 7333.333 = 457233.31255 -> ROUND(..., 2) = 457233.31
        assertEquals(new BigDecimal("457233.31"), TinhPhi.thanhTien(le, new BigDecimal("62.35"), "2026-12"));
    }

    @Test
    public void chiApKhoanPhiCuaToaNha() {
        List<KhoanPhi> phi = Arrays.asList(QUAN_LY, VE_SINH, GUI_XE, TOA_B_QUAN_LY);
        assertEquals(new BigDecimal("698500.00"), TinhPhi.tongTien(phi, canHo(TOA_A, "75.50"), CU, "2026-12"));
        assertEquals(new BigDecimal("900000.00"), TinhPhi.tongTien(phi, canHo(TOA_B, "100"), CU, "2026-12"));
    }

    @Test
    public void toaChuaCoKhoanPhiThiBoQua() {
        List<KhoanPhi> phi = Arrays.asList(QUAN_LY, VE_SINH);
        assertTrue(TinhPhi.coKhoanPhi(phi, canHo(TOA_A, "50"), CU));
        assertFalse(TinhPhi.coKhoanPhi(phi, canHo(TOA_B, "50"), CU));
    }

    @Test
    public void soTuanLaSoNgayThuHaiCuaThang() {
        assertEquals(4, TinhPhi.soTuan("2026-12"));
        assertEquals(5, TinhPhi.soTuan("2026-11"));
        assertEquals(5, TinhPhi.soTuan("2026-06")); // the 1st is a Monday
        assertEquals(4, TinhPhi.soTuan("2026-02")); // the 1st is a Sunday
        assertEquals(5, TinhPhi.soTuan("2031-03"));
    }

    @Test
    public void phiTheoTuanNhanSoTuanCuaThang() {
        KhoanPhi veSinh = new KhoanPhi(6, TOA_A, "Tòa", "Vệ sinh", KhoanPhi.CO_DINH, new BigDecimal("30000"));
        KhoanPhi tuoiCay = new KhoanPhi(7, TOA_A, "Tòa", "Tưới cây", KhoanPhi.THEO_M2, new BigDecimal("1000"));
        veSinh.chuKy = KhoanPhi.TUAN;
        tuoiCay.chuKy = KhoanPhi.TUAN;
        // Same numbers as the backend's weekly-fee.database.test.js.
        assertEquals(new BigDecimal("461750.00"),
                TinhPhi.tongTien(Arrays.asList(veSinh, tuoiCay), canHo(TOA_A, "62.35"), CU, "2031-03"));
        assertEquals(new BigDecimal("120000.00"), TinhPhi.thanhTien(veSinh, BigDecimal.ONE, "2026-12"));
    }
}
