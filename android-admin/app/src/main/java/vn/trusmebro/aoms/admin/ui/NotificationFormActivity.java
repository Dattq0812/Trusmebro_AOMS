package vn.trusmebro.aoms.admin.ui;

import android.content.Context;
import android.content.Intent;
import android.os.Bundle;
import android.view.View;
import android.widget.Toast;

import androidx.activity.EdgeToEdge;
import androidx.appcompat.app.AppCompatActivity;

import com.google.android.material.dialog.MaterialAlertDialogBuilder;
import com.google.android.material.snackbar.Snackbar;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.billing.KiemTra;
import vn.trusmebro.aoms.admin.data.ApartmentRepository;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.NhapStore;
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
    /** Result code when the form was saved as a draft instead of sent. */
    static final int DA_LUU_NHAP = RESULT_FIRST_USER;
    private static final String EXTRA_MA_NHAP = "maNhap";
    private static final String EXTRA_CAN_HO_ID = "canHoId";
    private static final String[] PHAM_VI = {ThongBao.TOAN_KHU, ThongBao.TOA_NHA, ThongBao.CAN_HO};
    private String[] nhanPhamVi;

    private ActivityNotificationFormBinding binding;
    /** Label → id for the building and apartment dropdowns. */
    private final Map<String, Integer> toaNha = new LinkedHashMap<>();
    private final Map<String, Integer> canHo = new LinkedHashMap<>();
    private List<CanHo> tatCa = Collections.emptyList();

    /** Opens the form with this apartment already chosen. */
    static Intent choCanHo(Context context, int canHoId) {
        return new Intent(context, NotificationFormActivity.class).putExtra(EXTRA_CAN_HO_ID, canHoId);
    }

    /** Opens a saved draft to edit or send. */
    static Intent suaNhap(Context context, String maNhap) {
        return new Intent(context, NotificationFormActivity.class).putExtra(EXTRA_MA_NHAP, maNhap);
    }

    private NhapStore nhapStore;
    /** The draft being edited, or null for a new notification. */
    private ThongBao nhap;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        EdgeToEdge.enable(this);
        super.onCreate(savedInstanceState);
        binding = ActivityNotificationFormBinding.inflate(getLayoutInflater());
        setContentView(binding.getRoot());
        Ui.padSystemBars(binding.getRoot());
        binding.toolbar.setNavigationOnClickListener(v -> finish());

        nhapStore = new NhapStore(this);
        nhap = nhapStore.tim(getIntent().getStringExtra(EXTRA_MA_NHAP));
        nhanPhamVi = getResources().getStringArray(R.array.pham_vi_thong_bao);
        Ui.danhSachChon(binding.edtPhamVi, nhanPhamVi);
        if (savedInstanceState == null) {
            int phamVi = getIntent().hasExtra(EXTRA_CAN_HO_ID) ? 2 : 0;
            if (nhap != null) {
                phamVi = Arrays.asList(PHAM_VI).indexOf(nhap.phamVi);
                binding.edtTieuDe.setText(nhap.tieuDe);
                binding.edtNoiDung.setText(nhap.noiDung);
            }
            binding.edtPhamVi.setText(nhanPhamVi[phamVi], false);
        }
        binding.edtPhamVi.setOnItemClickListener((p, v, pos, id) -> {
            binding.edtDoiTuong.setText("", false);
            binding.layoutDoiTuong.setError(null);
            capNhatDoiTuong();
        });
        binding.edtDoiTuong.setOnItemClickListener((p, v, pos, id) -> {
            binding.layoutDoiTuong.setError(null);
            hienNguoiNhan();
        });
        Ui.xoaLoiKhiSua(binding.layoutTieuDe, binding.layoutNoiDung);
        binding.btnGui.setOnClickListener(v -> gui());
        binding.btnLuuNhap.setOnClickListener(v -> luuNhap());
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
        hienNguoiNhan();
    }

    /** Shows under the last dropdown who would receive it: names for one apartment, a head count otherwise. */
    private void hienNguoiNhan() {
        int phamVi = phamVi();
        String nguoiNhan = nguoiNhan(phamVi, String.valueOf(binding.edtDoiTuong.getText()));
        binding.layoutPhamVi.setHelperText(phamVi == 0 ? nguoiNhan : null);
        binding.layoutDoiTuong.setHelperText(phamVi == 0 ? null : nguoiNhan);
    }

    private String nguoiNhan(int phamVi, String doiTuong) {
        List<CanHo> nhan = canNhan(phamVi, doiTuong);
        return nhan == null ? null
                : phamVi == 2 ? ApartmentAdapter.cuDan(this, nhan.get(0))
                : getString(R.string.so_cu_dan_nhan, CanHo.soCuDan(nhan));
    }

    /**
     * Apartments in the chosen scope. Null when nothing is chosen, or when no apartment has residents:
     * the list is not loaded yet, or the backend is too old to send cuDan, so who receives it is unknown.
     */
    private List<CanHo> canNhan(int phamVi, String doiTuong) {
        Integer id = phamVi == 1 ? toaNha.get(doiTuong) : phamVi == 2 ? canHo.get(doiTuong) : null;
        if (CanHo.soCuDan(tatCa) == 0 || (phamVi != 0 && id == null)) {
            return null;
        }
        List<CanHo> trong = new ArrayList<>();
        for (CanHo item : tatCa) {
            if (phamVi == 0 || id == (phamVi == 1 ? item.toaNhaId : item.id)) {
                trong.add(item);
            }
        }
        return trong;
    }

    private void taiDanhSach() {
        dangTai(true);
        Async.run(() -> new ApartmentRepository(this).danhSach(), new Async.Callback<List<CanHo>>() {
            @Override
            public void onSuccess(List<CanHo> rows) {
                dangTai(false);
                tatCa = rows;
                int phamVi = phamVi();
                Integer chonSan = doiTuongBanDau(phamVi);
                for (CanHo item : rows) {
                    String nhan = item.maCanHo + " · " + item.tenToaNha;
                    toaNha.put(item.tenToaNha, item.toaNhaId);
                    canHo.put(nhan, item.id);
                    if (chonSan != null && chonSan == (phamVi == 1 ? item.toaNhaId : item.id)
                            && binding.edtDoiTuong.length() == 0) {
                        binding.edtDoiTuong.setText(phamVi == 1 ? item.tenToaNha : nhan, false);
                    }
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

    /** The building or apartment the form was opened with (from a draft or an apartment), if any. */
    private Integer doiTuongBanDau(int phamVi) {
        if (phamVi == 0 || (nhap != null && !PHAM_VI[phamVi].equals(nhap.phamVi))) {
            return null;
        }
        if (nhap != null) {
            return phamVi == 1 ? nhap.toaNhaId : nhap.canHoId;
        }
        int canHoId = getIntent().getIntExtra(EXTRA_CAN_HO_ID, 0);
        return phamVi == 2 && canHoId != 0 ? canHoId : null;
    }

    /** A draft may be incomplete; only a completely empty one is refused. */
    private void luuNhap() {
        int phamVi = phamVi();
        String doiTuong = String.valueOf(binding.edtDoiTuong.getText());
        ThongBao moi = new ThongBao();
        moi.maNhap = nhap == null ? UUID.randomUUID().toString() : nhap.maNhap;
        moi.tieuDe = String.valueOf(binding.edtTieuDe.getText()).trim();
        moi.noiDung = String.valueOf(binding.edtNoiDung.getText()).trim();
        if (moi.tieuDe.isEmpty() && moi.noiDung.isEmpty()) {
            binding.layoutTieuDe.setError(getString(R.string.nhap_trong));
            binding.layoutTieuDe.requestFocus();
            return;
        }
        moi.phamVi = PHAM_VI[phamVi];
        // Without the apartment list (offline) the dropdown is empty; keep the target the form came with.
        moi.toaNhaId = phamVi != 1 ? null : tatCa.isEmpty() ? doiTuongBanDau(1) : toaNha.get(doiTuong);
        moi.canHoId = phamVi != 2 ? null : tatCa.isEmpty() ? doiTuongBanDau(2) : canHo.get(doiTuong);
        moi.taoLuc = Ui.bayGioUtc();
        nhapStore.luu(moi);
        Toast.makeText(this, R.string.da_luu_nhap, Toast.LENGTH_SHORT).show();
        setResult(DA_LUU_NHAP);
        finish();
    }

    private void gui() {
        int phamVi = phamVi();
        String tieuDe = String.valueOf(binding.edtTieuDe.getText()).trim();
        String noiDung = String.valueOf(binding.edtNoiDung.getText()).trim();
        String doiTuong = String.valueOf(binding.edtDoiTuong.getText());
        Integer id = phamVi == 1 ? toaNha.get(doiTuong) : phamVi == 2 ? canHo.get(doiTuong) : null;

        List<CanHo> nhan = canNhan(phamVi, doiTuong);
        binding.layoutDoiTuong.setError(phamVi != 0 && id == null ? (phamVi == 1 ? getString(R.string.chon_toa_nha) : getString(R.string.chon_can_ho))
                : nhan != null && CanHo.soCuDan(nhan) == 0 ? getString(R.string.khong_co_nguoi_nhan) : null);
        binding.layoutTieuDe.setError(KiemTra.batBuoc(tieuDe, getString(R.string.tieu_de), 150));
        binding.layoutNoiDung.setError(KiemTra.batBuoc(noiDung, getString(R.string.noi_dung), 10000));
        if (!Ui.hopLe(binding.layoutDoiTuong, binding.layoutTieuDe, binding.layoutNoiDung)) {
            return;
        }
        String den = phamVi == 0 ? getString(R.string.toan_bo_cu_dan) : getString(R.string.cu_dan_x, doiTuong);
        new MaterialAlertDialogBuilder(this)
                .setTitle(R.string.gui_thong_bao_hoi)
                .setMessage(Ui.dong(getString(R.string.gui_thong_bao_mo_ta, tieuDe, den), nguoiNhan(phamVi, doiTuong)))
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
                        if (nhap != null) {
                            nhapStore.xoa(nhap.maNhap);
                        }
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
        binding.btnLuuNhap.setEnabled(!loading);
    }
}
