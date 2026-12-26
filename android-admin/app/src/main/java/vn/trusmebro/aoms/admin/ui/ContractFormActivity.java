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
import com.google.android.material.textfield.MaterialAutoCompleteTextView;

import java.math.BigDecimal;
import java.util.LinkedHashMap;
import java.util.Map;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.billing.KiemTra;
import vn.trusmebro.aoms.admin.data.ApartmentRepository;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.ContractRepository;
import vn.trusmebro.aoms.admin.databinding.ActivityContractFormBinding;
import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.HopDong;

/**
 * Draft a lease between an owner and a tenant who both live in the apartment. EditText contents survive
 * rotation on their own; the ISO dates are saved explicitly.
 */
public class ContractFormActivity extends AppCompatActivity {
    private static final String EXTRA_CAN_HO_ID = "canHoId";

    private ActivityContractFormBinding binding;
    private int canHoId;
    private String batDau;   // yyyy-MM-dd
    private String ketThuc;  // yyyy-MM-dd or null
    /** Dropdown label ("name · email", so namesakes differ) to account id. */
    private final Map<String, Integer> chuSoHuu = new LinkedHashMap<>();
    private final Map<String, Integer> nguoiThue = new LinkedHashMap<>();

    static Intent intent(Context context, int canHoId) {
        return new Intent(context, ContractFormActivity.class).putExtra(EXTRA_CAN_HO_ID, canHoId);
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        EdgeToEdge.enable(this);
        super.onCreate(savedInstanceState);
        binding = ActivityContractFormBinding.inflate(getLayoutInflater());
        setContentView(binding.getRoot());
        Ui.padSystemBars(binding.getRoot());
        binding.toolbar.setNavigationOnClickListener(v -> finish());
        canHoId = getIntent().getIntExtra(EXTRA_CAN_HO_ID, 0);

        batDau = savedInstanceState == null ? Ui.homNayIso() : savedInstanceState.getString("batDau");
        ketThuc = savedInstanceState == null ? null : savedInstanceState.getString("ketThuc");
        binding.edtBatDau.setText(Ui.hienNgay(batDau));
        if (savedInstanceState == null) {
            // Same defaults as the backend.
            binding.edtNgayPhatHanh.setText("1");
            binding.edtNgayDenHan.setText("10");
        }
        binding.edtBatDau.setOnClickListener(v -> Ui.chonNgay(getSupportFragmentManager(),
                getString(R.string.ngay_bat_dau), batDau, iso -> {
                    batDau = iso;
                    binding.edtBatDau.setText(Ui.hienNgay(iso));
                    binding.layoutKetThuc.setError(null);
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
            }

            @Override
            public void afterTextChanged(Editable s) {
                if (s.length() == 0) {
                    ketThuc = null;
                }
            }
        });
        Ui.xoaLoiKhiSua(binding.layoutChuSoHuu, binding.layoutNguoiThue, binding.layoutKetThuc, binding.layoutTienThue,
                binding.layoutTienDatCoc, binding.layoutNgayPhatHanh, binding.layoutNgayDenHan);
        binding.btnLuu.setOnClickListener(v -> luu());
        taiCuDan();
    }

    @Override
    protected void onSaveInstanceState(Bundle outState) {
        super.onSaveInstanceState(outState);
        outState.putString("batDau", batDau);
        outState.putString("ketThuc", ketThuc);
    }

    private void taiCuDan() {
        dangTai(true);
        ApartmentRepository repository = new ApartmentRepository(this);
        Async.run(() -> repository.chiTiet(canHoId), new Async.Callback<CanHo>() {
            @Override
            public void onSuccess(CanHo canHo) {
                dangTai(false);
                for (CanHo.CuDan c : canHo.cuDan) {
                    ("CHU_SO_HUU".equals(c.vaiTroCuDan) ? chuSoHuu : nguoiThue).put(Ui.cham(c.hoTen, c.email), c.id);
                }
                dien(binding.edtChuSoHuu, chuSoHuu);
                dien(binding.edtNguoiThue, nguoiThue);
                if (chuSoHuu.isEmpty() || nguoiThue.isEmpty()) {
                    binding.btnLuu.setEnabled(false);
                    Snackbar.make(binding.getRoot(), R.string.can_du_hai_ben, Snackbar.LENGTH_INDEFINITE).show();
                }
            }

            @Override
            public void onError(Exception error) {
                dangTai(false);
                binding.btnLuu.setEnabled(false);
                if (!Ui.hetPhien(ContractFormActivity.this, error)) {
                    Snackbar.make(binding.getRoot(), ApiException.thongBao(error), Snackbar.LENGTH_INDEFINITE)
                            .setAction(R.string.thu_lai, v -> taiCuDan()).show();
                }
            }
        });
    }

    /** Fills a dropdown and picks the only choice; a choice restored after rotation is kept. */
    private static void dien(MaterialAutoCompleteTextView o, Map<String, Integer> nguoi) {
        Ui.danhSachChon(o, nguoi.keySet().toArray(new String[0]));
        if (nguoi.size() == 1) {
            o.setText(nguoi.keySet().iterator().next(), false);
        }
    }

    private void luu() {
        Integer chuId = chuSoHuu.get(Ui.chu(binding.layoutChuSoHuu));
        Integer thueId = nguoiThue.get(Ui.chu(binding.layoutNguoiThue));
        String tienThue = Ui.chu(binding.layoutTienThue);
        String datCoc = Ui.chu(binding.layoutTienDatCoc);
        String phatHanh = Ui.chu(binding.layoutNgayPhatHanh);
        String denHan = Ui.chu(binding.layoutNgayDenHan);
        String dieuKhoan = Ui.chu(binding.layoutDieuKhoan);

        binding.layoutChuSoHuu.setError(chuId == null ? getString(R.string.chon_ben_cho_thue) : null);
        binding.layoutNguoiThue.setError(thueId == null ? getString(R.string.chon_nguoi_thue) : null);
        binding.layoutKetThuc.setError(KiemTra.ngayKetThuc(batDau, ketThuc));
        binding.layoutTienThue.setError(KiemTra.soTien(tienThue, "tiền thuê"));
        binding.layoutTienDatCoc.setError(datCoc.isEmpty() || datCoc.matches("0+") ? null : KiemTra.soTien(datCoc, "tiền đặt cọc"));
        binding.layoutNgayPhatHanh.setError(KiemTra.ngayTrongThang(phatHanh));
        binding.layoutNgayDenHan.setError(KiemTra.ngayTrongThang(denHan));
        if (!Ui.hopLe(binding.layoutChuSoHuu, binding.layoutNguoiThue, binding.layoutKetThuc, binding.layoutTienThue,
                binding.layoutTienDatCoc, binding.layoutNgayPhatHanh, binding.layoutNgayDenHan)) {
            return;
        }

        String batDauGui = batDau;
        String ketThucGui = ketThuc;
        ContractRepository repository = new ContractRepository(this);
        dangTai(true);
        Async.run(() -> repository.tao(canHoId, chuId, thueId, batDauGui, ketThucGui, new BigDecimal(tienThue),
                datCoc.isEmpty() ? null : new BigDecimal(datCoc), Integer.parseInt(phatHanh), Integer.parseInt(denHan),
                dieuKhoan.isEmpty() ? null : dieuKhoan), new Async.Callback<HopDong>() {
            @Override
            public void onSuccess(HopDong result) {
                setResult(RESULT_OK);
                finish();
            }

            @Override
            public void onError(Exception error) {
                dangTai(false);
                if (!Ui.hetPhien(ContractFormActivity.this, error)) {
                    Snackbar.make(binding.getRoot(), ApiException.thongBao(error), Snackbar.LENGTH_LONG).show();
                }
            }
        });
    }

    private void dangTai(boolean loading) {
        binding.progress.setVisibility(loading ? View.VISIBLE : View.INVISIBLE);
        binding.btnLuu.setEnabled(!loading);
    }
}
