package vn.trusmebro.aoms.admin.ui;

import android.content.Context;
import android.content.Intent;
import android.os.Bundle;

import androidx.activity.EdgeToEdge;
import androidx.appcompat.app.AppCompatActivity;
import androidx.fragment.app.Fragment;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.databinding.ActivityHostBinding;

/** Shows one screen opened from the home grid full-screen with a back arrow. */
public class HostActivity extends AppCompatActivity {
    static final String KHOAN_PHI = "khoan_phi";
    static final String DICH_VU = "dich_vu";
    static final String THONG_BAO = "thong_bao";
    static final String BAO_CAO = "bao_cao";
    static final String THU_PHI = "thu_phi";
    /** Same screen as THU_PHI, opened on the "Công nợ" tab. */
    static final String CONG_NO = "cong_no";
    /** Leases, opened on the "Sắp hết hạn" filter. */
    static final String HOP_DONG = "hop_dong";
    private static final String EXTRA_MAN_HINH = "manHinh";

    static Intent intent(Context context, String manHinh) {
        return new Intent(context, HostActivity.class).putExtra(EXTRA_MAN_HINH, manHinh);
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        EdgeToEdge.enable(this);
        super.onCreate(savedInstanceState);
        ActivityHostBinding binding = ActivityHostBinding.inflate(getLayoutInflater());
        setContentView(binding.getRoot());
        Ui.padSystemBars(binding.getRoot());
        binding.toolbar.setNavigationOnClickListener(v -> finish());

        String manHinh = String.valueOf(getIntent().getStringExtra(EXTRA_MAN_HINH));
        Fragment fragment;
        switch (manHinh) {
            case KHOAN_PHI:
                binding.toolbar.setTitle(R.string.tab_khoan_phi);
                fragment = new FeesFragment();
                break;
            case DICH_VU:
                binding.toolbar.setTitle(R.string.tien_ich_dich_vu);
                fragment = new ServicesFragment();
                break;
            case THU_PHI:
                binding.toolbar.setTitle(R.string.tab_thu_phi);
                fragment = new PaymentsFragment();
                break;
            case CONG_NO:
                binding.toolbar.setTitle(R.string.tab_thu_phi);
                fragment = PaymentsFragment.moTab(1);
                break;
            case HOP_DONG:
                binding.toolbar.setTitle(R.string.hop_dong);
                fragment = ContractsFragment.sapHetHan();
                break;
            case THONG_BAO:
                binding.toolbar.setTitle(R.string.thong_bao);
                fragment = new NotificationsFragment();
                break;
            default:
                binding.toolbar.setTitle(R.string.tab_bao_cao);
                fragment = new ReportFragment();
                break;
        }
        if (savedInstanceState == null) {
            getSupportFragmentManager().beginTransaction().replace(R.id.content, fragment).commit();
        }
    }
}
