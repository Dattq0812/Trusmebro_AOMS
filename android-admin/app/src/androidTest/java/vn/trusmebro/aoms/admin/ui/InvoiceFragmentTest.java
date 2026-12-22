package vn.trusmebro.aoms.admin.ui;

import static org.junit.Assert.assertEquals;

import android.content.Context;
import android.widget.AutoCompleteTextView;
import android.widget.TextView;

import androidx.test.core.app.ActivityScenario;
import androidx.test.core.app.ApplicationProvider;
import androidx.test.ext.junit.runners.AndroidJUnit4;
import androidx.test.platform.app.InstrumentationRegistry;

import com.google.android.material.bottomnavigation.BottomNavigationView;

import org.junit.After;
import org.junit.Before;
import org.junit.Test;
import org.junit.runner.RunWith;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.data.MayChu;
import vn.trusmebro.aoms.admin.data.Session;

/** Xoay màn Hóa đơn. Không cần backend: máy chủ trỏ vào cổng đóng nên danh sách chỉ báo lỗi kết nối. */
@RunWith(AndroidJUnit4.class)
public class InvoiceFragmentTest {
    private static final long NGAY_29_01_2027 = 1801180800000L;
    private final Context context = ApplicationProvider.getApplicationContext();

    @Before
    public void dangNhapGia() throws Exception {
        MayChu.doi(context, "http://127.0.0.1:9");
        new Session(context).save("token-gia", "Quản lý", Session.QUAN_LY);
    }

    @After
    public void xoaPhien() {
        new Session(context).clear();
        context.getSharedPreferences("may_chu", Context.MODE_PRIVATE).edit().clear().commit();
    }

    @Test
    public void xoayGiuHanNopVaDuThang() {
        try (ActivityScenario<MainActivity> scenario = ActivityScenario.launch(MainActivity.class)) {
            scenario.onActivity(a -> ((BottomNavigationView) a.findViewById(R.id.nav)).setSelectedItemId(R.id.nav_hoa_don));
            InstrumentationRegistry.getInstrumentation().waitForIdleSync();
            scenario.onActivity(a -> hoaDon(a).datHanNop(NGAY_29_01_2027));

            scenario.recreate();
            InstrumentationRegistry.getInstrumentation().waitForIdleSync();

            scenario.onActivity(a -> {
                assertEquals("29/01/2027", ((TextView) a.findViewById(R.id.edtHanNop)).getText().toString());
                assertEquals("2027-01-29", hoaDon(a).hanNop); // the value sent to the backend
                assertEquals(6, ((AutoCompleteTextView) a.findViewById(R.id.edtThang)).getAdapter().getCount());
            });
        }
    }

    private static InvoiceFragment hoaDon(MainActivity activity) {
        return (InvoiceFragment) activity.getSupportFragmentManager().findFragmentById(R.id.content);
    }
}
