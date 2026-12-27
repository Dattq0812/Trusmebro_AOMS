package vn.trusmebro.aoms.admin.ui;

import android.Manifest;
import android.content.Intent;
import android.os.Build;
import android.os.Bundle;
import android.view.Menu;
import android.view.MenuItem;
import android.view.View;

import androidx.activity.EdgeToEdge;
import androidx.activity.result.ActivityResultLauncher;
import androidx.activity.result.contract.ActivityResultContracts;
import androidx.annotation.NonNull;
import androidx.appcompat.app.AppCompatActivity;
import androidx.fragment.app.Fragment;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.data.Session;
import vn.trusmebro.aoms.admin.databinding.ActivityMainBinding;

/**
 * Manager: bottom navigation Trang chủ · Căn hộ · Hóa đơn · Sự cố · Tôi; the
 * remaining screens open from the home grid. Technician: no navigation, only assigned incidents.
 */
public class MainActivity extends AppCompatActivity {
    private Session session;
    private ActivityMainBinding binding;
    private boolean kyThuat;
    private int tab = R.id.nav_trang_chu;
    private final ActivityResultLauncher<String> xinQuyenThongBao = registerForActivityResult(
            new ActivityResultContracts.RequestPermission(), duocPhep -> { });

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        EdgeToEdge.enable(this);
        super.onCreate(savedInstanceState);
        session = new Session(this);
        binding = ActivityMainBinding.inflate(getLayoutInflater());
        setContentView(binding.getRoot());
        Ui.padSystemBars(binding.getRoot());

        setSupportActionBar(binding.toolbar);
        binding.toolbar.setSubtitle(getString(R.string.xin_chao, session.hoTen()));
        kyThuat = Session.KY_THUAT.equals(session.vaiTro());
        if (kyThuat) {
            binding.nav.setVisibility(View.GONE);
            setTitle(R.string.su_co_duoc_giao);
            if (savedInstanceState == null) {
                getSupportFragmentManager().beginTransaction().replace(R.id.content, new IncidentsFragment()).commit();
            }
            return;
        }
        NhacNoJob.henGio(this);
        if (savedInstanceState == null && Build.VERSION.SDK_INT >= 33) {
            // Asks at most twice in the app's life; Android ignores later requests.
            xinQuyenThongBao.launch(Manifest.permission.POST_NOTIFICATIONS);
        }
        binding.nav.setOnItemSelectedListener(item -> {
            moTab(item.getItemId());
            return true;
        });
        // Tapping the current tab again would only reload it.
        binding.nav.setOnItemReselectedListener(item -> { });
        if (savedInstanceState == null) {
            // The first item starts selected, so selecting it again would hit the reselect no-op.
            moTab(R.id.nav_trang_chu);
        } else {
            // Fragment is restored by the FragmentManager; only the toolbar needs re-applying.
            tab = savedInstanceState.getInt("tab", R.id.nav_trang_chu);
            hienKhung();
        }
    }

    /** Used by the home grid to jump to a tab. */
    void chonTab(int id) {
        binding.nav.setSelectedItemId(id);
    }

    private void moTab(int id) {
        tab = id;
        hienKhung();
        getSupportFragmentManager().beginTransaction().replace(R.id.content, manHinh(tab)).commit();
    }

    /** Home has its own greeting header, so the toolbar is hidden there. */
    private void hienKhung() {
        binding.toolbar.setVisibility(tab == R.id.nav_trang_chu ? View.GONE : View.VISIBLE);
        setTitle(tieuDe(tab));
    }

    private static Fragment manHinh(int id) {
        if (id == R.id.nav_can_ho) return new ApartmentTabsFragment();
        if (id == R.id.nav_hoa_don) return new InvoiceFragment();
        if (id == R.id.nav_su_co) return new IncidentsFragment();
        if (id == R.id.nav_toi) return new ProfileFragment();
        return new HomeFragment();
    }

    private static int tieuDe(int id) {
        if (id == R.id.nav_can_ho) return R.string.tab_can_ho;
        if (id == R.id.nav_hoa_don) return R.string.tab_hoa_don;
        if (id == R.id.nav_su_co) return R.string.tab_su_co;
        if (id == R.id.nav_toi) return R.string.tai_khoan;
        return R.string.tab_trang_chu;
    }

    @Override
    protected void onSaveInstanceState(@NonNull Bundle outState) {
        super.onSaveInstanceState(outState);
        outState.putInt("tab", tab);
    }

    void dangXuat() {
        session.clear();
        NhacNoJob.huy(this);
        startActivity(new Intent(this, LoginActivity.class));
        finish();
    }

    /** Managers log out from the "Tôi" tab; technicians have no tabs, so they get a toolbar action. */
    @Override
    public boolean onCreateOptionsMenu(Menu menu) {
        if (kyThuat) {
            menu.add(Menu.NONE, R.id.action_dang_xuat, Menu.NONE, R.string.dang_xuat)
                    .setIcon(R.drawable.ic_logout)
                    .setShowAsAction(MenuItem.SHOW_AS_ACTION_IF_ROOM);
        }
        return true;
    }

    @Override
    public boolean onOptionsItemSelected(@NonNull MenuItem item) {
        if (item.getItemId() == R.id.action_dang_xuat) {
            dangXuat();
            return true;
        }
        return super.onOptionsItemSelected(item);
    }
}
