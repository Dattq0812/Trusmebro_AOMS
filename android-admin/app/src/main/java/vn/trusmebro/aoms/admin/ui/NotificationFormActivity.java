package vn.trusmebro.aoms.admin.ui;

import android.content.Intent;
import android.os.Bundle;
import android.view.View;

import androidx.activity.EdgeToEdge;
import androidx.appcompat.app.AppCompatActivity;

import com.google.android.material.dialog.MaterialAlertDialogBuilder;
import com.google.android.material.snackbar.Snackbar;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.billing.KiemTra;
import vn.trusmebro.aoms.admin.data.ApartmentRepository;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.ServiceRepository;
import vn.trusmebro.aoms.admin.databinding.ActivityNotificationFormBinding;
import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.ThongBao;

/**
 * Send a notification to the whole estate, one building or one apartment. The backend delivers it
 * to every resident living there today. Text fields and the dropdown text survive rotation on their
 * own; the chosen scope is re-derived from the dropdown text.
 */
public class NotificationFormActivity extends AppCompatActivity {
    static final String KET_QUA = "soNguoiNhan";
    private static final String[] PHAM_VI = {ThongBao.TOAN_KHU, ThongBao.TOA_NHA, ThongBao.CAN_HO};
    private String[] nhanPhamVi;

    private ActivityNotificationFormBinding binding;
    /** Label → id for the building and apartment dropdowns. */
    private final Map<String, Integer> toaNha = new LinkedHashMap<>();
    private final Map<String, Integer> canHo = new LinkedHashMap<>();

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        EdgeToEdge.enable(this);
        super.onCreate(savedInstanceState);
        binding = ActivityNotificationFormBinding.inflate(getLayoutInflater());
        setContentView(binding.getRoot());
        Ui.padSystemBars(binding.getRoot());
        binding.toolbar.setNavigationOnClickListener(v -> finish());

        nhanPhamVi = getResources().getStringArray(R.array.pham_vi_thong_bao);
        Ui.danhSachChon(binding.edtPhamVi, nhanPhamVi);
        if (savedInstanceState == null) {
            binding.edtPhamVi.setText(nhanPhamVi[0], false);
        }
        binding.edtPhamVi.setOnItemClickListener((p, v, pos, id) -> {
            binding.edtDoiTuong.setText("", false);
            capNhatDoiTuong();
        });
        binding.edtDoiTuong.setOnItemClickListener((p, v, pos, id) -> binding.layoutDoiTuong.setError(null));
        Ui.xoaLoiKhiSua(binding.layoutTieuDe, binding.layoutNoiDung);
        binding.btnGui.setOnClickListener(v -> gui());
        taiDanhSach();
    }

    private int phamVi() {
        String text = String.valueOf(binding.edtPhamVi.getText());
        for (int i = 0; i < nhanPhamVi.length; i++) {
            if (nhanPhamVi[i].equals(text)) return i;
        }
        return 0;
    }

    private void capNhatDoiTuong() {
        int phamVi = phamVi();
        binding.layoutDoiTuong.setVisibility(phamVi == 0 ? View.GONE : View.VISIBLE);
        binding.layoutDoiTuong.setHint(phamVi == 1 ? R.string.toa_nha : R.string.can_ho);
        Map<String, Integer> nguon = phamVi == 1 ? toaNha : canHo;
        binding.edtDoiTuong.setSimpleItems(nguon.keySet().toArray(new String[0]));
    }

    private void taiDanhSach() {
        dangTai(true);
        Async.run(() -> new ApartmentRepository(this).danhSach(), new Async.Callback<List<CanHo>>() {
            @Override
            public void onSuccess(List<CanHo> rows) {
                dangTai(false);
                for (CanHo item : rows) {
                    toaNha.put(item.tenToaNha, item.toaNhaId);
                    canHo.put(item.maCanHo + " · " + item.tenToaNha, item.id);
                }
                capNhatDoiTuong();
            }

            @Override
            public void onError(Exception error) {
                dangTai(false);
                if (!Ui.hetPhien(NotificationFormActivity.this, error)) {
                    binding.layoutDoiTuong.setError(ApiException.thongBao(error));
                    capNhatDoiTuong();
                }
            }
        });
    }

    private void gui() {
        int phamVi = phamVi();
        String tieuDe = String.valueOf(binding.edtTieuDe.getText()).trim();
        String noiDung = String.valueOf(binding.edtNoiDung.getText()).trim();
        String doiTuong = String.valueOf(binding.edtDoiTuong.getText());
        Integer id = phamVi == 1 ? toaNha.get(doiTuong) : phamVi == 2 ? canHo.get(doiTuong) : null;

        binding.layoutDoiTuong.setError(phamVi != 0 && id == null ? (phamVi == 1 ? getString(R.string.chon_toa_nha) : getString(R.string.chon_can_ho)) : null);
        binding.layoutTieuDe.setError(KiemTra.batBuoc(tieuDe, getString(R.string.tieu_de), 150));
        binding.layoutNoiDung.setError(KiemTra.batBuoc(noiDung, getString(R.string.noi_dung), 10000));
        if (!Ui.hopLe(binding.layoutDoiTuong, binding.layoutTieuDe, binding.layoutNoiDung)) {
            return;
        }
        String nguoiNhan = phamVi == 0 ? getString(R.string.toan_bo_cu_dan) : getString(R.string.cu_dan_x, doiTuong);
        new MaterialAlertDialogBuilder(this)
                .setTitle(R.string.gui_thong_bao_hoi)
                .setMessage(getString(R.string.gui_thong_bao_mo_ta, tieuDe, nguoiNhan))
                .setNegativeButton(R.string.huy, null)
                .setPositiveButton(R.string.gui, (d, w) -> guiThat(PHAM_VI[phamVi], tieuDe, noiDung,
                        phamVi == 1 ? id : null, phamVi == 2 ? id : null))
                .show();
    }

    private void guiThat(String phamVi, String tieuDe, String noiDung, Integer toaNhaId, Integer canHoId) {
        dangTai(true);
        Async.run(() -> new ServiceRepository(this).guiThongBao(tieuDe, noiDung, phamVi, toaNhaId, canHoId),
                new Async.Callback<Integer>() {
                    @Override
                    public void onSuccess(Integer soNguoiNhan) {
                        setResult(RESULT_OK, new Intent().putExtra(KET_QUA, soNguoiNhan));
                        finish();
                    }

                    @Override
                    public void onError(Exception error) {
                        dangTai(false);
                        if (!Ui.hetPhien(NotificationFormActivity.this, error)) {
                            Snackbar.make(binding.getRoot(), ApiException.thongBao(error), Snackbar.LENGTH_LONG).show();
                        }
                    }
                });
    }

    private void dangTai(boolean loading) {
        binding.progress.setVisibility(loading ? View.VISIBLE : View.INVISIBLE);
        binding.btnGui.setEnabled(!loading);
    }
}
