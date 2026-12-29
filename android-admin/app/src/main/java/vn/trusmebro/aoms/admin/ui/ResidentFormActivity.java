package vn.trusmebro.aoms.admin.ui;

import android.content.Context;
import android.content.Intent;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextWatcher;
import android.view.View;

import androidx.activity.EdgeToEdge;
import androidx.appcompat.app.AppCompatActivity;

import com.google.android.material.snackbar.Snackbar;

import java.util.Locale;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.billing.KiemTra;
import vn.trusmebro.aoms.admin.data.ApartmentRepository;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.databinding.ActivityResidentFormBinding;

/**
 * Attach a resident to an apartment: either create a new CU_DAN account first, or use an existing
 * account id. EditText contents survive rotation on their own; the ISO dates are saved explicitly.
 */
public class ResidentFormActivity extends AppCompatActivity {
    private static final String EXTRA_CAN_HO_ID = "canHoId";
    /** Result: the start date (yyyy-MM-dd) of the resident just added. */
    static final String KET_QUA_BAT_DAU = "batDau";
    private static final String[] VAI_TRO = {"CHU_SO_HUU", "NGUOI_THUE"};
    private String[] nhanVaiTro;

    private ActivityResidentFormBinding binding;
    private ApartmentRepository repository;
    private int canHoId;
    private String batDau;   // yyyy-MM-dd
    private String ketThuc;  // yyyy-MM-dd or null

    static Intent intent(Context context, int canHoId) {
        return new Intent(context, ResidentFormActivity.class).putExtra(EXTRA_CAN_HO_ID, canHoId);
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        EdgeToEdge.enable(this);
        super.onCreate(savedInstanceState);
        binding = ActivityResidentFormBinding.inflate(getLayoutInflater());
        setContentView(binding.getRoot());
        Ui.padSystemBars(binding.getRoot());
        binding.toolbar.setNavigationOnClickListener(v -> finish());
        repository = new ApartmentRepository(this);
        canHoId = getIntent().getIntExtra(EXTRA_CAN_HO_ID, 0);

        batDau = savedInstanceState == null ? Ui.homNayIso() : savedInstanceState.getString("batDau");
        ketThuc = savedInstanceState == null ? null : savedInstanceState.getString("ketThuc");
        binding.edtBatDau.setText(Ui.hienNgay(batDau));

        nhanVaiTro = getResources().getStringArray(R.array.vai_tro_cu_dan);
        Ui.danhSachChon(binding.edtVaiTro, nhanVaiTro);
        binding.toggleLoai.addOnButtonCheckedListener((group, id, checked) -> {
            if (checked) {
                hienLoai(id == R.id.btnMoi);
            }
        });
        hienLoai(binding.toggleLoai.getCheckedButtonId() == R.id.btnMoi);

        binding.edtBatDau.setOnClickListener(v -> Ui.chonNgay(getSupportFragmentManager(),
                getString(R.string.ngay_bat_dau), batDau, iso -> {
                    batDau = iso;
                    binding.edtBatDau.setText(Ui.hienNgay(iso));
                    binding.layoutBatDau.setError(null);
                }));
        binding.edtKetThuc.setOnClickListener(v -> Ui.chonNgay(getSupportFragmentManager(),
                getString(R.string.ngay_ket_thuc), ketThuc != null ? ketThuc : batDau, iso -> {
                    ketThuc = iso;
                    binding.edtKetThuc.setText(Ui.hienNgay(iso));
                }));
        // The clear-text end icon empties the field; drop the stored date with it.
        binding.edtKetThuc.addTextChangedListener(new TextWatcher() {
            @Override
            public void beforeTextChanged(CharSequence s, int start, int count, int after) {
            }

            @Override
            public void onTextChanged(CharSequence s, int start, int before, int count) {
                binding.layoutKetThuc.setError(null);
            }

            @Override
            public void afterTextChanged(Editable s) {
                if (s.length() == 0) {
                    ketThuc = null;
                }
            }
        });
        binding.edtVaiTro.setOnItemClickListener((p, v, pos, id) -> binding.layoutVaiTro.setError(null));
        Ui.xoaLoiKhiSua(binding.layoutHoTen, binding.layoutEmail, binding.layoutSdt, binding.layoutMatKhau,
                binding.layoutIdNguoiDung);
        binding.btnLuu.setOnClickListener(v -> luu());
    }

    @Override
    protected void onSaveInstanceState(Bundle outState) {
        super.onSaveInstanceState(outState);
        outState.putString("batDau", batDau);
        outState.putString("ketThuc", ketThuc);
    }

    private void hienLoai(boolean taiKhoanMoi) {
        binding.nhomMoi.setVisibility(taiKhoanMoi ? View.VISIBLE : View.GONE);
        binding.layoutIdNguoiDung.setVisibility(taiKhoanMoi ? View.GONE : View.VISIBLE);
    }

    private void luu() {
        boolean taiKhoanMoi = binding.toggleLoai.getCheckedButtonId() == R.id.btnMoi;
        String hoTen = text(binding.edtHoTen);
        String email = text(binding.edtEmail).toLowerCase(Locale.ROOT);
        String sdt = text(binding.edtSdt);
        String matKhau = String.valueOf(binding.edtMatKhau.getText());
        String idText = text(binding.edtIdNguoiDung);
        int vaiTroIndex = java.util.Arrays.asList(nhanVaiTro).indexOf(text(binding.edtVaiTro));

        if (taiKhoanMoi) {
            binding.layoutHoTen.setError(KiemTra.batBuoc(hoTen, getString(R.string.ho_ten), 100));
            binding.layoutEmail.setError(KiemTra.email(email));
            binding.layoutSdt.setError(KiemTra.sdt(sdt));
            binding.layoutMatKhau.setError(KiemTra.matKhau(matKhau));
        } else {
            binding.layoutIdNguoiDung.setError(KiemTra.idDuong(idText));
        }
        binding.layoutVaiTro.setError(vaiTroIndex < 0 ? getString(R.string.chon_vai_tro) : null);
        binding.layoutBatDau.setError(batDau == null ? getString(R.string.chon_ngay_bat_dau) : null);
        binding.layoutKetThuc.setError(KiemTra.ngayKetThuc(batDau, ketThuc));
        boolean hopLe = taiKhoanMoi
                ? Ui.hopLe(binding.layoutHoTen, binding.layoutEmail, binding.layoutSdt, binding.layoutMatKhau,
                binding.layoutVaiTro, binding.layoutBatDau, binding.layoutKetThuc)
                : Ui.hopLe(binding.layoutIdNguoiDung, binding.layoutVaiTro, binding.layoutBatDau, binding.layoutKetThuc);
        if (!hopLe) {
            return;
        }

        String vaiTro = VAI_TRO[vaiTroIndex];
        String batDauGui = batDau;
        String ketThucGui = ketThuc;
        int[] taoMoi = {0}; // id of an account created in this attempt, for partial-failure recovery
        dangTai(true);
        Async.run(() -> {
            int nguoiDungId;
            if (taiKhoanMoi) {
                nguoiDungId = repository.taoTaiKhoanCuDan(email, matKhau, hoTen, sdt.isEmpty() ? null : sdt);
                taoMoi[0] = nguoiDungId;
            } else {
                nguoiDungId = Integer.parseInt(idText);
            }
            repository.ganCuDan(canHoId, nguoiDungId, vaiTro, batDauGui, ketThucGui);
            return true;
        }, new Async.Callback<Boolean>() {
            @Override
            public void onSuccess(Boolean ok) {
                setResult(RESULT_OK, new Intent().putExtra(KET_QUA_BAT_DAU, batDauGui));
                finish();
            }

            @Override
            public void onError(Exception error) {
                dangTai(false);
                if (Ui.hetPhien(ResidentFormActivity.this, error)) {
                    return;
                }
                String message = ApiException.thongBao(error);
                if (taoMoi[0] != 0) {
                    // Account exists now; retrying "new account" would hit "email already used".
                    binding.toggleLoai.check(R.id.btnCoSan);
                    binding.edtIdNguoiDung.setText(String.valueOf(taoMoi[0]));
                    message = getString(R.string.tao_tk_chua_gan, taoMoi[0], message);
                } else if (error instanceof ApiException && ((ApiException) error).status == 409 && taiKhoanMoi) {
                    binding.layoutEmail.setError(message);
                }
                Snackbar.make(binding.getRoot(), message, Snackbar.LENGTH_LONG).show();
            }
        });
    }

    private static String text(android.widget.TextView view) {
        return String.valueOf(view.getText()).trim();
    }

    private void dangTai(boolean loading) {
        binding.progress.setVisibility(loading ? View.VISIBLE : View.INVISIBLE);
        binding.btnLuu.setEnabled(!loading);
    }
}
