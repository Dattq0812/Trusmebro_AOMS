package vn.trusmebro.aoms.admin.ui;

import static androidx.test.espresso.Espresso.closeSoftKeyboard;
import static androidx.test.espresso.Espresso.onView;
import static androidx.test.espresso.action.ViewActions.click;
import static androidx.test.espresso.action.ViewActions.replaceText;
import static androidx.test.espresso.action.ViewActions.scrollTo;
import static androidx.test.espresso.assertion.ViewAssertions.matches;
import static androidx.test.espresso.matcher.RootMatchers.isDialog;
import static androidx.test.espresso.matcher.ViewMatchers.isDisplayed;
import static androidx.test.espresso.matcher.ViewMatchers.withId;
import static androidx.test.espresso.matcher.ViewMatchers.withText;
import static org.junit.Assert.assertEquals;

import android.content.Context;

import androidx.test.core.app.ActivityScenario;
import androidx.test.core.app.ApplicationProvider;
import androidx.test.ext.junit.runners.AndroidJUnit4;

import org.junit.After;
import org.junit.Before;
import org.junit.Test;
import org.junit.runner.RunWith;

import vn.trusmebro.aoms.admin.BuildConfig;
import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.data.MayChu;

/**
 * Test giao diện màn đăng nhập và hộp chọn máy chủ. Không cần backend: chỉ kiểm tra
 * phần kiểm tra form và việc lưu địa chỉ máy chủ.
 */
@RunWith(AndroidJUnit4.class)
public class LoginActivityTest {
    private final Context context = ApplicationProvider.getApplicationContext();
    private ActivityScenario<LoginActivity> scenario;

    @Before
    public void moManDangNhap() {
        // Xóa phiên và máy chủ đã lưu để luôn bắt đầu ở màn đăng nhập với máy chủ mặc định.
        context.getSharedPreferences("session", Context.MODE_PRIVATE).edit().clear().commit();
        context.getSharedPreferences("may_chu", Context.MODE_PRIVATE).edit().clear().commit();
        scenario = ActivityScenario.launch(LoginActivity.class);
    }

    @After
    public void dong() {
        scenario.close();
    }

    @Test
    public void hienFormVaMayChuMacDinh() {
        onView(withId(R.id.edtEmail)).check(matches(isDisplayed()));
        onView(withId(R.id.edtMatKhau)).check(matches(isDisplayed()));
        onView(withId(R.id.btnDangNhap)).check(matches(isDisplayed()));
        onView(withId(R.id.txtMayChu)).check(matches(withText(mayChu(MayChu.chuanHoa(BuildConfig.API_BASE_URL)))));
    }

    @Test
    public void boTrongCaHaiOBaoLoi() {
        onView(withId(R.id.btnDangNhap)).perform(scrollTo(), click());
        onView(withId(R.id.txtLoi)).check(matches(isDisplayed()))
                .check(matches(withText(R.string.nhap_email_mat_khau)));
    }

    @Test
    public void thieuMatKhauBaoLoi() {
        onView(withId(R.id.edtEmail)).perform(replaceText("quanly@aoms.vn"));
        closeSoftKeyboard();
        onView(withId(R.id.btnDangNhap)).perform(scrollTo(), click());
        onView(withId(R.id.txtLoi)).check(matches(withText(R.string.nhap_email_mat_khau)));
    }

    @Test
    public void chonRenderRoiLuuThiDoiMayChu() {
        onView(withId(R.id.btnDoiMayChu)).perform(scrollTo(), click());
        onView(withId(R.id.btnRender)).inRoot(isDialog()).perform(click());
        onView(withId(R.id.edtUrl)).inRoot(isDialog()).check(matches(withText(MayChu.RENDER)));
        onView(withId(android.R.id.button1)).inRoot(isDialog()).perform(click());

        onView(withId(R.id.txtMayChu)).check(matches(withText(mayChu(MayChu.RENDER))));
        assertEquals(MayChu.RENDER, MayChu.hienTai(context));
    }

    @Test
    public void diaChiSaiThiBaoLoiVaKhongLuu() {
        String macDinh = MayChu.hienTai(context);
        onView(withId(R.id.btnDoiMayChu)).perform(scrollTo(), click());
        onView(withId(R.id.edtUrl)).inRoot(isDialog()).perform(replaceText("may-chu-sai"));
        onView(withId(android.R.id.button1)).inRoot(isDialog()).perform(click());

        // Hộp thoại vẫn mở và hiện lỗi từ KiemTra.diaChiMayChu.
        onView(withText("Bắt đầu bằng http:// hoặc https://")).inRoot(isDialog()).check(matches(isDisplayed()));
        onView(withId(android.R.id.button2)).inRoot(isDialog()).perform(click());
        assertEquals(macDinh, MayChu.hienTai(context));
    }

    @Test
    public void huyThiGiuNguyenMayChu() {
        String macDinh = MayChu.hienTai(context);
        onView(withId(R.id.btnDoiMayChu)).perform(scrollTo(), click());
        onView(withId(R.id.btnRender)).inRoot(isDialog()).perform(click());
        onView(withId(android.R.id.button2)).inRoot(isDialog()).perform(click());

        onView(withId(R.id.txtMayChu)).check(matches(withText(mayChu(macDinh))));
        assertEquals(macDinh, MayChu.hienTai(context));
    }

    private String mayChu(String url) {
        return context.getString(R.string.may_chu_x, url);
    }
}
