package vn.trusmebro.aoms.admin.ui;

import android.content.Intent;
import android.os.Bundle;
import android.view.View;
import android.view.inputmethod.EditorInfo;

import androidx.activity.EdgeToEdge;
import androidx.appcompat.app.AppCompatActivity;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.MayChu;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.AuthRepository;
import vn.trusmebro.aoms.admin.data.Session;
import vn.trusmebro.aoms.admin.databinding.ActivityLoginBinding;

public class LoginActivity extends AppCompatActivity {
    private ActivityLoginBinding binding;
    private AuthRepository auth;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        EdgeToEdge.enable(this);
        super.onCreate(savedInstanceState);
        Session session = new Session(this);
        if (session.token() != null) {
            moManHinhChinh();
            return;
        }
        auth = new AuthRepository(this);
        binding = ActivityLoginBinding.inflate(getLayoutInflater());
        setContentView(binding.getRoot());
        Ui.padSystemBars(binding.getRoot());

        hienMayChu();
        binding.btnDoiMayChu.setOnClickListener(v -> MayChuDialog.mo(this, url -> {
            MayChu.doi(this, url);
            hienMayChu();
            binding.txtLoi.setVisibility(View.GONE);
        }));
        binding.btnDangNhap.setOnClickListener(v -> dangNhap());
        binding.edtMatKhau.setOnEditorActionListener((v, actionId, event) -> {
            if (actionId == EditorInfo.IME_ACTION_DONE) {
                dangNhap();
                return true;
            }
            return false;
        });
    }

    private void dangNhap() {
        String email = String.valueOf(binding.edtEmail.getText()).trim();
        String matKhau = String.valueOf(binding.edtMatKhau.getText());
        if (email.isEmpty() || matKhau.isEmpty()) {
            hienLoi(getString(R.string.nhap_email_mat_khau));
            return;
        }
        dangTai(true);
        Async.run(() -> {
            auth.dangNhap(email, matKhau);
            return true;
        }, new Async.Callback<Boolean>() {
            @Override
            public void onSuccess(Boolean result) {
                moManHinhChinh();
            }

            @Override
            public void onError(Exception error) {
                dangTai(false);
                hienLoi(ApiException.thongBao(error));
            }
        });
    }

    private void hienMayChu() {
        binding.txtMayChu.setText(getString(R.string.may_chu_x, MayChu.hienTai(this)));
    }

    private void dangTai(boolean loading) {
        binding.btnDangNhap.setEnabled(!loading);
        binding.btnDoiMayChu.setEnabled(!loading);
        binding.progress.setVisibility(loading ? View.VISIBLE : View.GONE);
        if (loading) {
            binding.txtLoi.setVisibility(View.GONE);
        }
    }

    private void hienLoi(String message) {
        binding.txtLoi.setText(message);
        binding.txtLoi.setVisibility(View.VISIBLE);
    }

    private void moManHinhChinh() {
        // Clear the task: after a rotation during login, finish() would close only the old copy of this screen.
        startActivity(new Intent(this, MainActivity.class)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK));
        finish();
    }
}
