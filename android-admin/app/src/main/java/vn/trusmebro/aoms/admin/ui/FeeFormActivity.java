package vn.trusmebro.aoms.admin.ui;

import android.content.Context;
import android.content.Intent;
import android.os.Bundle;
import android.view.View;
import android.widget.Toast;

import androidx.activity.EdgeToEdge;
import androidx.appcompat.app.AppCompatActivity;

import com.google.android.material.snackbar.Snackbar;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.billing.KiemTra;
import vn.trusmebro.aoms.admin.data.ApartmentRepository;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.BillingRepository;
import vn.trusmebro.aoms.admin.databinding.ActivityFeeFormBinding;
import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.KhoanPhi;

/**
 * Create or edit a fee. Field text survives rotation through the EditTexts' own saved state;
 * the selected building id is saved explicitly.
 */
public class FeeFormActivity extends AppCompatActivity {
    private static final String EXTRA_ID = "id";
    private static final String EXTRA_TOA_NHA_ID = "toaNhaId";
    private static final String EXTRA_TEN_TOA_NHA = "tenToaNha";
    private static final String EXTRA_TEN = "ten";
    private static final String EXTRA_CACH_TINH = "cachTinh";
    private static final String EXTRA_DON_GIA = "donGia";
    private static final String EXTRA_CHU_KY = "chuKy";

    private ActivityFeeFormBinding binding;
    private BillingRepository billing;
    private int khoanPhiId;          // 0 = create
    private int toaNhaId;            // selected building
    /** Building name to id, built from the apartment list (there is no /toa-nha endpoint yet). */
    private final Map<String, Integer> toaNha = new LinkedHashMap<>();

    static Intent suaIntent(Context context, KhoanPhi phi) {
        return new Intent(context, FeeFormActivity.class)
                .putExtra(EXTRA_ID, phi.id)
                .putExtra(EXTRA_TOA_NHA_ID, phi.toaNhaId)
                .putExtra(EXTRA_TEN_TOA_NHA, phi.tenToaNha)
                .putExtra(EXTRA_TEN, phi.ten)
                .putExtra(EXTRA_CACH_TINH, phi.cachTinh)
                .putExtra(EXTRA_DON_GIA, phi.donGia.stripTrailingZeros().toPlainString())
                .putExtra(EXTRA_CHU_KY, phi.chuKy);
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        EdgeToEdge.enable(this);
        super.onCreate(savedInstanceState);
        binding = ActivityFeeFormBinding.inflate(getLayoutInflater());
        setContentView(binding.getRoot());
        Ui.padSystemBars(binding.getRoot());
        binding.toolbar.setNavigationOnClickListener(v -> finish());
        billing = new BillingRepository(this);

        khoanPhiId = getIntent().getIntExtra(EXTRA_ID, 0);
        toaNhaId = savedInstanceState != null
                ? savedInstanceState.getInt(EXTRA_TOA_NHA_ID)
                : getIntent().getIntExtra(EXTRA_TOA_NHA_ID, 0);
        binding.toolbar.setTitle(khoanPhiId == 0 ? R.string.them_khoan_phi : R.string.sua_khoan_phi);

        String[] nhan = new String[KhoanPhi.CACH_TINH.length];
        for (int i = 0; i < nhan.length; i++) {
            nhan[i] = KhoanPhi.nhanCachTinh(KhoanPhi.CACH_TINH[i]);
        }
        Ui.danhSachChon(binding.edtCachTinh, nhan);
        Ui.danhSachChon(binding.edtChuKy, new String[]{
                KhoanPhi.nhanChuKy(KhoanPhi.THANG), KhoanPhi.nhanChuKy(KhoanPhi.TUAN)});
        if (savedInstanceState == null) {
            binding.edtChuKy.setText(KhoanPhi.nhanChuKy(getIntent().getStringExtra(EXTRA_CHU_KY)), false);
        }

        if (savedInstanceState == null && khoanPhiId != 0) {
            binding.edtTen.setText(getIntent().getStringExtra(EXTRA_TEN));
            binding.edtCachTinh.setText(KhoanPhi.nhanCachTinh(getIntent().getStringExtra(EXTRA_CACH_TINH)), false);
            binding.edtDonGia.setText(getIntent().getStringExtra(EXTRA_DON_GIA));
        }
        if (khoanPhiId != 0) {
            // PATCH /khoan-phi cannot move a fee to another building.
            binding.edtToaNha.setText(getIntent().getStringExtra(EXTRA_TEN_TOA_NHA), false);
            binding.layoutToaNha.setEnabled(false);
            binding.layoutToaNha.setHelperText(getString(R.string.khong_doi_toa_nha));
        } else {
            taiToaNha();
        }
        binding.edtToaNha.setOnItemClickListener((parent, v, position, id) ->
                toaNhaId = new ArrayList<>(toaNha.values()).get(position));

        Ui.xoaLoiKhiSua(binding.layoutTen, binding.layoutDonGia);
        binding.edtCachTinh.setOnItemClickListener((p, v, pos, id) -> {
            binding.layoutCachTinh.setError(null);
            binding.layoutDonGia.setHelperText(KhoanPhi.CACH_TINH[pos].equals(KhoanPhi.THEO_M2)
                    ? getString(R.string.goi_y_theo_m2) : getString(R.string.goi_y_theo_can));
        });
        binding.btnLuu.setOnClickListener(v -> luu());
    }

    @Override
    protected void onSaveInstanceState(Bundle outState) {
        super.onSaveInstanceState(outState);
        outState.putInt(EXTRA_TOA_NHA_ID, toaNhaId);
    }

    private void taiToaNha() {
        dangTai(true);
        Async.run(() -> new ApartmentRepository(this).danhSach(), new Async.Callback<List<CanHo>>() {
            @Override
            public void onSuccess(List<CanHo> canHo) {
                dangTai(false);
                for (CanHo item : canHo) {
                    toaNha.put(item.tenToaNha, item.toaNhaId);
                }
                binding.edtToaNha.setSimpleItems(toaNha.keySet().toArray(new String[0]));
                if (toaNha.size() == 1 && toaNhaId == 0) {
                    toaNhaId = toaNha.values().iterator().next();
                    binding.edtToaNha.setText(toaNha.keySet().iterator().next(), false);
                }
            }

            @Override
            public void onError(Exception error) {
                dangTai(false);
                if (!Ui.hetPhien(FeeFormActivity.this, error)) {
                    binding.layoutToaNha.setError(ApiException.thongBao(error));
                }
            }
        });
    }

    private void luu() {
        String ten = String.valueOf(binding.edtTen.getText()).trim();
        String donGiaText = String.valueOf(binding.edtDonGia.getText()).trim();
        int cachTinhIndex = indexCachTinh(String.valueOf(binding.edtCachTinh.getText()));

        binding.layoutToaNha.setError(khoanPhiId == 0 && toaNhaId == 0 ? getString(R.string.chon_toa_nha) : null);
        binding.layoutTen.setError(KiemTra.batBuoc(ten, getString(R.string.ten_khoan_phi), 100));
        binding.layoutCachTinh.setError(cachTinhIndex < 0 ? getString(R.string.chon_cach_tinh) : null);
        binding.layoutDonGia.setError(KiemTra.donGia(donGiaText));
        if (!Ui.hopLe(binding.layoutToaNha, binding.layoutTen, binding.layoutCachTinh, binding.layoutDonGia)) {
            return;
        }

        String cachTinh = KhoanPhi.CACH_TINH[cachTinhIndex];
        BigDecimal donGia = new BigDecimal(donGiaText);
        String chuKy = KhoanPhi.nhanChuKy(KhoanPhi.TUAN).equals(String.valueOf(binding.edtChuKy.getText()))
                ? KhoanPhi.TUAN : KhoanPhi.THANG;
        dangTai(true);
        Async.run(() -> khoanPhiId == 0
                        ? billing.taoKhoanPhi(toaNhaId, ten, cachTinh, donGia, chuKy)
                        : billing.suaKhoanPhi(khoanPhiId, ten, cachTinh, donGia, chuKy),
                new Async.Callback<KhoanPhi>() {
                    @Override
                    public void onSuccess(KhoanPhi result) {
                        if (KhoanPhi.TUAN.equals(chuKy) && !chuKy.equals(result.chuKy)) {
                            // An older backend ignores chuKy and answers without it.
                            Toast.makeText(FeeFormActivity.this, R.string.chua_ho_tro_phi_tuan, Toast.LENGTH_LONG).show();
                        }
                        setResult(RESULT_OK);
                        finish();
                    }

                    @Override
                    public void onError(Exception error) {
                        dangTai(false);
                        if (!Ui.hetPhien(FeeFormActivity.this, error)) {
                            Snackbar.make(binding.getRoot(), ApiException.thongBao(error), Snackbar.LENGTH_LONG).show();
                        }
                    }
                });
    }

    private static int indexCachTinh(String nhan) {
        for (int i = 0; i < KhoanPhi.CACH_TINH.length; i++) {
            if (KhoanPhi.nhanCachTinh(KhoanPhi.CACH_TINH[i]).equals(nhan)) {
                return i;
            }
        }
        return -1;
    }

    private void dangTai(boolean loading) {
        binding.progress.setVisibility(loading ? View.VISIBLE : View.INVISIBLE);
        binding.btnLuu.setEnabled(!loading);
    }
}
