package vn.trusmebro.aoms.admin.ui;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertTrue;

import android.content.Context;
import android.widget.TextView;

import androidx.test.core.app.ActivityScenario;
import androidx.test.core.app.ApplicationProvider;
import androidx.test.ext.junit.runners.AndroidJUnit4;

import org.junit.After;
import org.junit.Before;
import org.junit.Test;
import org.junit.runner.RunWith;

import java.util.List;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.data.MayChu;
import vn.trusmebro.aoms.admin.data.NhapStore;
import vn.trusmebro.aoms.admin.data.Session;
import vn.trusmebro.aoms.admin.model.ThongBao;

/** Lưu nháp thông báo. Không cần backend: máy chủ trỏ vào cổng đóng, danh sách căn hộ không tải được. */
@RunWith(AndroidJUnit4.class)
public class NhapThongBaoTest {
    private final Context context = ApplicationProvider.getApplicationContext();

    @Before
    public void dangNhapGia() throws Exception {
        MayChu.doi(context, "http://127.0.0.1:9");
        new Session(context).save("token-gia", "Quản lý thử nháp", Session.QUAN_LY);
        xoaHetNhap();
    }

    @After
    public void xoaPhien() {
        xoaHetNhap();
        new Session(context).clear();
        context.getSharedPreferences("may_chu", Context.MODE_PRIVATE).edit().clear().commit();
    }

    /** Only the drafts of this test's fake account; the real account's drafts have another key. */
    private void xoaHetNhap() {
        NhapStore store = new NhapStore(context);
        for (ThongBao tb : store.danhSach()) {
            store.xoa(tb.maNhap);
        }
    }

    @Test
    public void luuNhapTrongBiTuChoi() {
        try (ActivityScenario<NotificationFormActivity> scenario = ActivityScenario.launch(NotificationFormActivity.class)) {
            scenario.onActivity(a -> {
                a.findViewById(R.id.btnLuuNhap).performClick();
                assertTrue(!a.isFinishing());
            });
        }
        assertEquals(0, new NhapStore(context).danhSach().size());
    }

    @Test
    public void suaNhapGiuDoiTuongVaKhongTaoBanMoi() {
        ThongBao cu = new ThongBao();
        cu.maNhap = "a";
        cu.tieuDe = "Cắt nước";
        cu.noiDung = "";
        cu.phamVi = ThongBao.CAN_HO;
        cu.canHoId = 12;
        cu.taoLuc = "2026-12-01T00:00:00Z";
        new NhapStore(context).luu(cu);

        try (ActivityScenario<NotificationFormActivity> scenario =
                     ActivityScenario.launch(NotificationFormActivity.suaNhap(context, "a"))) {
            scenario.onActivity(a -> assertEquals("Cắt nước", ((TextView) a.findViewById(R.id.edtTieuDe)).getText().toString()));
            scenario.onActivity(a -> ((TextView) a.findViewById(R.id.edtNoiDung)).setText("Sáng thứ Bảy"));
            scenario.recreate();
            // The list cannot load here, so wait for the failed request to re-enable the button.
            for (int i = 0; i < 50; i++) {
                boolean[] san = new boolean[1];
                scenario.onActivity(a -> san[0] = a.findViewById(R.id.btnLuuNhap).isEnabled());
                if (san[0]) break;
                android.os.SystemClock.sleep(100);
            }
            scenario.onActivity(a -> a.findViewById(R.id.btnLuuNhap).performClick());
        }

        List<ThongBao> rows = new NhapStore(context).danhSach();
        assertEquals(1, rows.size());
        assertEquals("Sáng thứ Bảy", rows.get(0).noiDung);
        assertEquals(Integer.valueOf(12), rows.get(0).canHoId);
        assertNotNull(rows.get(0).taoLuc);
    }
}
