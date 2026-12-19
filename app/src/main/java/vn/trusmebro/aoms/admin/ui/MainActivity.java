package vn.trusmebro.aoms.admin.ui;

import android.content.Intent;
import android.os.Bundle;
import android.view.Menu;
import android.view.MenuItem;
import android.view.View;

import androidx.activity.EdgeToEdge;
import androidx.annotation.NonNull;
import androidx.appcompat.app.AppCompatActivity;
import androidx.fragment.app.Fragment;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.data.Session;
import vn.trusmebro.aoms.admin.databinding.ActivityMainBinding;

public class MainActivity extends AppCompatActivity {
    private Session session;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        EdgeToEdge.enable(this);
        super.onCreate(savedInstanceState);
        session = new Session(this);
        ActivityMainBinding binding = ActivityMainBinding.inflate(getLayoutInflater());
        setContentView(binding.getRoot());
        Ui.padSystemBars(binding.getRoot());

        setSupportActionBar(binding.toolbar);
        binding.toolbar.setSubtitle(getString(R.string.xin_chao, session.hoTen()));
        if (Session.KY_THUAT.equals(session.vaiTro())) {
            // Technicians only work on incidents assigned to them: no navigation, one screen.
            binding.nav.setVisibility(View.GONE);
            setTitle(R.string.su_co_duoc_giao);
            if (savedInstanceState == null) {
                getSupportFragmentManager().beginTransaction().replace(R.id.content, new IncidentsFragment()).commit();
            }
            return;
        }
        // Bottom bar on phones, navigation rail on tablets (layout-w600dp); both are NavigationBarView.
        binding.nav.setOnItemSelectedListener(item -> {
            tab = item.getItemId();
            setTitle(tieuDe(tab));
            getSupportFragmentManager().beginTransaction().replace(R.id.content, manHinh(tab)).commit();
            return true;
        });
        if (savedInstanceState == null) {
            binding.nav.setSelectedItemId(R.id.nav_can_ho);
        } else {
            // Fragment is restored by the FragmentManager; only the title needs re-applying.
            tab = savedInstanceState.getInt("tab", R.id.nav_can_ho);
            setTitle(tieuDe(tab));
        }
    }

    private int tab = R.id.nav_can_ho;

    private static Fragment manHinh(int id) {
        if (id == R.id.nav_hoa_don) return new InvoiceFragment();
        if (id == R.id.nav_thu_phi) return new PaymentsFragment();
        if (id == R.id.nav_su_co) return new IncidentsFragment();
        if (id == R.id.nav_them) return new MoreFragment();
        return new ApartmentsFragment();
    }

    private static int tieuDe(int id) {
        if (id == R.id.nav_hoa_don) return R.string.tab_hoa_don;
        if (id == R.id.nav_thu_phi) return R.string.tab_thu_phi;
        if (id == R.id.nav_su_co) return R.string.tab_su_co;
        if (id == R.id.nav_them) return R.string.tab_them;
        return R.string.tab_can_ho;
    }

    @Override
    protected void onSaveInstanceState(@NonNull Bundle outState) {
        super.onSaveInstanceState(outState);
        outState.putInt("tab", tab);
    }

    private void dangXuat() {
        session.clear();
        startActivity(new Intent(this, LoginActivity.class));
        finish();
    }

    @Override
    public boolean onCreateOptionsMenu(Menu menu) {
        menu.add(Menu.NONE, R.id.action_dang_xuat, Menu.NONE, R.string.dang_xuat)
                .setIcon(R.drawable.ic_logout)
                .setShowAsAction(MenuItem.SHOW_AS_ACTION_IF_ROOM);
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
