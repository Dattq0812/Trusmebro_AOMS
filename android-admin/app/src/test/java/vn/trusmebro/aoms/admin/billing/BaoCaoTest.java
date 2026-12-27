package vn.trusmebro.aoms.admin.billing;

import static org.junit.Assert.assertEquals;

import org.junit.Test;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Map;

import vn.trusmebro.aoms.admin.model.BaoCaoDong;
import vn.trusmebro.aoms.admin.model.DatTienIch;
import vn.trusmebro.aoms.admin.model.SuCo;

public class BaoCaoTest {
    @Test
    public void phanTramThuChiDu100KhiThuHet() {
        assertEquals(0, BaoCao.phanTramThu(BigDecimal.ZERO, BigDecimal.ZERO)); // no invoice yet
        assertEquals(33, BaoCao.phanTramThu(new BigDecimal("1"), new BigDecimal("3")));
        assertEquals(99, BaoCao.phanTramThu(new BigDecimal("999.99"), new BigDecimal("1000.00")));
        assertEquals(100, BaoCao.phanTramThu(new BigDecimal("1000.00"), new BigDecimal("1000")));
    }

    @Test
    public void sauThangQuaNamMoiVaCongCacToaNha() {
        List<BaoCaoDong> rows = Arrays.asList(
                new BaoCaoDong("2026-01", new BigDecimal("100.50"), null),
                new BaoCaoDong("2026-01", new BigDecimal("200.00"), null), // second building, same month
                new BaoCaoDong("2025-09", new BigDecimal("50"), null),
                new BaoCaoDong("2025-07", new BigDecimal("999"), null));   // older than the window
        Map<String, BigDecimal> result = BaoCao.theoThang(rows, "2026-01", 6, true);

        assertEquals(Arrays.asList("2025-08", "2025-09", "2025-10", "2025-11", "2025-12", "2026-01"),
                new ArrayList<>(result.keySet()));
        assertEquals(new BigDecimal("300.50"), result.get("2026-01"));
        assertEquals(new BigDecimal("50"), result.get("2025-09"));
        assertEquals(BigDecimal.ZERO, result.get("2025-12"));
    }

    @Test
    public void tienIchDungNhieuNhatTrongThangDungDau() {
        List<DatTienIch> list = Arrays.asList(
                dat(1, "Phòng gym", "2026-12-05T03:00:00.000Z", 3),
                dat(2, "Hồ bơi", "2026-12-05T03:00:00.000Z", 10),
                dat(1, "Phòng gym", "2026-12-20T03:00:00.000Z", 2),
                dat(2, "Hồ bơi", "2026-12-28T03:00:00.000Z", 4),
                dat(5, "Hồ bơi", "2026-12-06T03:00:00.000Z", 1),       // same name in another building
                dat(3, "Sân tennis", "2026-11-15T03:00:00.000Z", 50)); // another month
        Map<String, Integer> result = BaoCao.tienIchTheoLuotDat(list, "2026-12", 5);

        assertEquals(Arrays.asList("Hồ bơi", "Phòng gym", "Hồ bơi #5"), new ArrayList<>(result.keySet()));
        assertEquals(Integer.valueOf(14), result.get("Hồ bơi"));
        assertEquals(Integer.valueOf(5), result.get("Phòng gym"));
        assertEquals(1, BaoCao.tienIchTheoLuotDat(list, "2026-12", 1).size());
        assertEquals(0, BaoCao.tienIchTheoLuotDat(list, "2026-10", 5).size());
    }

    private static DatTienIch dat(int tienIchId, String ten, String batDau, int soLuong) {
        DatTienIch d = new DatTienIch();
        d.tienIchId = tienIchId;
        d.tenTienIch = ten;
        d.batDau = batDau;
        d.soLuong = soLuong;
        return d;
    }

    @Test
    public void congNoDungCotTongCongNo() {
        List<BaoCaoDong> rows = Arrays.asList(
                new BaoCaoDong("2026-12", null, new BigDecimal("458500.00")),
                new BaoCaoDong("2026-12", null, new BigDecimal("1000.00")));
        assertEquals(new BigDecimal("459500.00"), BaoCao.theoThang(rows, "2026-12", 1, false).get("2026-12"));
    }

    private static BaoCaoDong dichVu(String loai, String trangThai, int soLuong) {
        BaoCaoDong row = new BaoCaoDong();
        row.loai = loai;
        row.trangThai = trangThai;
        row.soLuong = soLuong;
        return row;
    }

    @Test
    public void dichVuDemTongVaChoDuyetTheoLoai() {
        Map<String, int[]> result = BaoCao.dichVuTheoLoai(Arrays.asList(
                dichVu("THANG_MAY", "DA_DUYET", 2),
                dichVu("THANG_MAY", "CHO_DUYET", 1),
                dichVu("DICH_VU", "CHO_DUYET", 3),
                dichVu("KHACH_THAM", "DA_DANG_KY", 5),
                dichVu("LA", "CHO_DUYET", 9)));

        assertEquals(Arrays.asList(BaoCao.LOAI_DICH_VU), new ArrayList<>(result.keySet()));
        assertEquals(3, result.get("THANG_MAY")[0]);
        assertEquals(1, result.get("THANG_MAY")[1]);
        assertEquals(3, result.get("DICH_VU")[1]);
        assertEquals(5, result.get("KHACH_THAM")[0]);
        assertEquals(0, result.get("KHACH_THAM")[1]);
    }

    @Test
    public void thoiGianXuLyTrungBinhChiTinhSuCoDaHoanTat() {
        List<SuCo> list = Arrays.asList(
                suCo("2026-12-01T08:00:00.000Z", "2026-12-01T10:00:00.000Z"),  // 2 h
                suCo("2026-12-31T22:00:00.000Z", "2027-01-01T02:00:00.000Z"),  // 4 h, across the new year
                suCo("2026-12-02T08:00:00.000Z", null),                        // not finished
                suCo("2026-12-03T08:00:00.000Z", "sai-dinh-dang"));             // malformed
        BaoCao.ThoiGianXuLy result = BaoCao.thoiGianXuLyTrungBinh(list);

        assertEquals(2, result.soSuCo);
        assertEquals(180, result.trungBinhPhut);
        assertEquals(0, BaoCao.thoiGianXuLyTrungBinh(new ArrayList<>()).soSuCo);
    }

    private static SuCo suCo(String taoLuc, String hoanTatLuc) {
        SuCo sc = new SuCo();
        sc.taoLuc = taoLuc;
        sc.hoanTatLuc = hoanTatLuc;
        return sc;
    }

    @Test
    public void suCoGomTheoTrangThaiTheoThuTuQuyTrinh() {
        BaoCaoDong a = new BaoCaoDong();
        a.trangThai = SuCo.MOI;
        a.soLuong = 2;
        BaoCaoDong b = new BaoCaoDong();
        b.trangThai = SuCo.MOI;
        b.soLuong = 1;
        BaoCaoDong c = new BaoCaoDong();
        c.trangThai = SuCo.DA_DONG;
        c.soLuong = 4;
        Map<String, Integer> result = BaoCao.suCoTheoTrangThai(Arrays.asList(c, a, b), SuCo.TRANG_THAI);

        assertEquals(Arrays.asList(SuCo.TRANG_THAI), new ArrayList<>(result.keySet()));
        assertEquals(Integer.valueOf(3), result.get(SuCo.MOI));
        assertEquals(Integer.valueOf(0), result.get(SuCo.DANG_XU_LY));
        assertEquals(Integer.valueOf(4), result.get(SuCo.DA_DONG));
    }
}
