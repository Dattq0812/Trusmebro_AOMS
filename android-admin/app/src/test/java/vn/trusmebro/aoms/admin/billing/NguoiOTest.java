package vn.trusmebro.aoms.admin.billing;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import org.junit.Test;

import java.math.BigDecimal;
import java.util.Arrays;
import java.util.List;

import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.HoaDon;

public class NguoiOTest {
    private static CanHo can(int id, String ma, CanHo.CuDan... cuDan) {
        CanHo canHo = new CanHo(id, 1, ma, "Tòa A", BigDecimal.TEN);
        canHo.cuDan = Arrays.asList(cuDan);
        return canHo;
    }

    private static CanHo.CuDan nguoi(int id, String ten, String vaiTro, String batDau) {
        CanHo.CuDan c = new CanHo.CuDan();
        c.id = id;
        c.hoTen = ten;
        c.vaiTroCuDan = vaiTro;
        c.batDau = batDau;
        return c;
    }

    private static HoaDon no(int canHoId, String thang, String tien) {
        HoaDon hd = new HoaDon();
        hd.canHoId = canHoId;
        hd.thang = thang;
        hd.tongTien = new BigDecimal(tien);
        return hd;
    }

    @Test
    public void gomTheoNguoiVaKhongTinhThangTruocKhiVaoO() {
        List<NguoiO> list = NguoiO.gom(Arrays.asList(
                can(1, "A-101", nguoi(7, "Bình", "CHU_SO_HUU", "2026-01-01"), nguoi(8, "Đạt", "NGUOI_THUE", "2026-12-15")),
                can(2, "A-102", nguoi(7, "Bình", "CHU_SO_HUU", "2026-01-01")),
                can(3, "A-103", nguoi(9, "An", "NGUOI_THUE", "2026-01-01"))),
                Arrays.asList(no(1, "2026-10", "100"), no(1, "2026-11", "100"), no(1, "2026-12", "100"),
                        no(2, "2026-12", "50")));

        NguoiO binh = list.get(0);
        assertEquals("Bình", binh.thongTin.hoTen);
        assertEquals(2, binh.canHo.size());
        assertEquals(4, binh.chuaDong.size());
        assertEquals(3, binh.thangNo.size()); // 12/2026 is owed by both apartments but is one month
        assertEquals(new BigDecimal("350"), binh.tongNo);
        assertTrue(binh.noTrenNguong());

        NguoiO dat = list.get(1); // moved in during 12/2026
        assertEquals("[2026-12]", dat.thangNo.toString());
        assertFalse(dat.noTrenNguong());

        assertEquals(BigDecimal.ZERO, list.get(2).tongNo);
    }

    @Test
    public void timKhongCanGoDau() {
        NguoiO dat = NguoiO.gom(Arrays.asList(can(1, "A-101", nguoi(8, "Đạt", "NGUOI_THUE", "2026-12-15"))),
                Arrays.asList()).get(0);
        assertTrue(dat.khop("dat"));
        assertTrue(dat.khop("a-101"));
        assertTrue(dat.khop(""));
        assertFalse(dat.khop("binh"));
    }
}
