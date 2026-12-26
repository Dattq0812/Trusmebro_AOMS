package vn.trusmebro.aoms.admin.ui;

import android.content.ActivityNotFoundException;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import android.text.InputType;
import android.view.View;

import androidx.activity.EdgeToEdge;
import androidx.activity.result.ActivityResultLauncher;
import androidx.activity.result.contract.ActivityResultContracts;
import androidx.appcompat.app.AppCompatActivity;

import com.google.android.material.dialog.MaterialAlertDialogBuilder;
import com.google.android.material.snackbar.Snackbar;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.ContractRepository;
import vn.trusmebro.aoms.admin.databinding.ActivityContractDetailBinding;
import vn.trusmebro.aoms.admin.databinding.DialogFieldBinding;
import vn.trusmebro.aoms.admin.model.HopDong;

/** One lease. The single action button follows {@link HopDong#buoc()}: attach the PDF, sign, then end. */
public class ContractDetailActivity extends AppCompatActivity {
    private static final String EXTRA_ID = "hopDongId";

    private ActivityContractDetailBinding binding;
    private ContractRepository repository;
    private int hopDongId;

    private final ActivityResultLauncher<String> chonPdf = registerForActivityResult(
            new ActivityResultContracts.GetContent(), tep -> {
                if (tep != null) {
                    dinhKem(tep);
                }
            });

    static Intent intent(Context context, int hopDongId) {
        return new Intent(context, ContractDetailActivity.class).putExtra(EXTRA_ID, hopDongId);
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        EdgeToEdge.enable(this);
        super.onCreate(savedInstanceState);
        binding = ActivityContractDetailBinding.inflate(getLayoutInflater());
        setContentView(binding.getRoot());
        Ui.padSystemBars(binding.getRoot());
        binding.toolbar.setNavigationOnClickListener(v -> finish());
        binding.txtTrangThai.setOnClickListener(v -> tai());
        binding.btnThayPdf.setOnClickListener(v -> moChonPdf());
        hopDongId = getIntent().getIntExtra(EXTRA_ID, 0);
        repository = new ContractRepository(this);
        tai();
    }

    private void tai() {
        dangTai(true);
        binding.txtTrangThai.setVisibility(View.GONE);
        Async.run(() -> repository.chiTiet(hopDongId), new Async.Callback<HopDong>() {
            @Override
            public void onSuccess(HopDong result) {
                dangTai(false);
                hien(result);
            }

            @Override
            public void onError(Exception error) {
                dangTai(false);
                if (!Ui.hetPhien(ContractDetailActivity.this, error)) {
                    binding.noiDung.setVisibility(View.GONE);
                    binding.txtTrangThai.setText(getString(R.string.cham_thu_lai, ApiException.thongBao(error)));
                    binding.txtTrangThai.setVisibility(View.VISIBLE);
                }
            }
        });
    }

    private void hien(HopDong hd) {
        binding.noiDung.setVisibility(View.VISIBLE);
        binding.txtTieuDe.setText(hd.maHopDong);
        Ui.nhanHopDong(binding.txtNhan, hd.trangThai);
        binding.txtTienThue.setText(getString(R.string.tien_moi_thang, Ui.tien(hd.tienThue)));
        binding.txtThongTin.setText(Ui.dong(
                getString(R.string.hop_dong_thong_tin, hd.maCanHo, hd.tenToaNha,
                        hd.tenChuSoHuu == null ? getString(R.string.khong_ghi) : hd.tenChuSoHuu, hd.tenNguoiThue,
                        thoiHan(this, hd), Ui.tien(hd.tienDatCoc), hd.ngayPhatHanh, hd.ngayDenHan),
                hd.dieuKhoan == null ? null : getString(R.string.dieu_khoan_x, hd.dieuKhoan),
                hd.lyDoChamDut == null ? null : getString(R.string.ly_do_cham_dut_x, hd.lyDoChamDut)));
        binding.txtPdf.setText(hd.pdfTaiLenLuc == null ? getString(R.string.chua_co_pdf)
                : getString(R.string.pdf_trang_thai, Ui.thoiGianTuServer(hd.pdfTaiLenLuc),
                xacNhan(hd.chuSoHuuXacNhanLuc), xacNhan(hd.nguoiThueXacNhanLuc)));
        binding.btnThayPdf.setVisibility(hd.thayDuocPdf() ? View.VISIBLE : View.GONE);

        HopDong.Buoc buoc = hd.buoc();
        binding.btnHanhDong.setVisibility(View.VISIBLE);
        if (buoc == HopDong.Buoc.DINH_KEM_PDF) {
            binding.btnHanhDong.setText(R.string.dinh_kem_pdf);
            binding.btnHanhDong.setOnClickListener(v -> moChonPdf());
        } else if (buoc == HopDong.Buoc.KY) {
            binding.btnHanhDong.setText(R.string.ky_hop_dong);
            binding.btnHanhDong.setOnClickListener(v -> ky());
        } else if (buoc == HopDong.Buoc.CHAM_DUT) {
            binding.btnHanhDong.setText(R.string.cham_dut_hop_dong);
            binding.btnHanhDong.setOnClickListener(v -> Ui.chonNgay(getSupportFragmentManager(),
                    getString(R.string.ngay_cham_dut), Ui.homNayIso(), this::chamDut));
        } else {
            binding.btnHanhDong.setVisibility(View.GONE);
        }
    }

    static String thoiHan(Context context, HopDong hd) {
        return hd.ngayKetThuc == null ? context.getString(R.string.khong_thoi_han, Ui.ngayTuServer(hd.ngayBatDau))
                : context.getString(R.string.tu_ngay_den, Ui.ngayTuServer(hd.ngayBatDau), Ui.ngayTuServer(hd.ngayKetThuc));
    }

    private String xacNhan(String luc) {
        return luc == null ? getString(R.string.chua_xac_nhan) : getString(R.string.da_xac_nhan_luc, Ui.thoiGianTuServer(luc));
    }

    private void moChonPdf() {
        try {
            chonPdf.launch("application/pdf");
        } catch (ActivityNotFoundException e) {
            Snackbar.make(binding.getRoot(), R.string.khong_co_app_chon_tep, Snackbar.LENGTH_LONG).show();
        }
    }

    private void dinhKem(Uri tep) {
        thucHien(() -> repository.dinhKemPdf(hopDongId, tep), R.string.da_dinh_kem_pdf);
    }

    private void ky() {
        new MaterialAlertDialogBuilder(this)
                .setTitle(R.string.ky_hop_dong_hoi)
                .setMessage(R.string.ky_hop_dong_mo_ta)
                .setNegativeButton(R.string.huy, null)
                .setPositiveButton(R.string.ky_hop_dong, (d, w) -> thucHien(() -> repository.ky(hopDongId), R.string.da_ky_hop_dong))
                .show();
    }

    private void chamDut(String ngay) {
        DialogFieldBinding form = DialogFieldBinding.inflate(getLayoutInflater());
        form.layoutO.setHint(R.string.ly_do_khong_bat_buoc);
        form.layoutO.setHelperText(getString(R.string.cham_dut_goi_y));
        form.layoutO.setCounterEnabled(true);
        form.layoutO.setCounterMaxLength(1000);
        form.edtO.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE
                | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        Ui.hopThoaiForm(this, getString(R.string.cham_dut_het_ngay, Ui.hienNgay(ngay)), form.getRoot(), R.string.cham_dut, dialog -> {
            String lyDo = Ui.chu(form.layoutO);
            form.layoutO.setError(lyDo.length() > 1000 ? getString(R.string.toi_da_ky_tu, 1000) : null);
            if (!Ui.hopLe(form.layoutO)) {
                return false;
            }
            thucHien(() -> repository.chamDut(hopDongId, ngay, lyDo.isEmpty() ? null : lyDo), R.string.da_cham_dut_hop_dong);
            return true;
        });
    }

    private interface Viec {
        void chay() throws Exception;
    }

    /** Runs the action, then reloads either way: a refusal usually means the lease changed elsewhere. */
    private void thucHien(Viec viec, int thanhCong) {
        dangTai(true);
        Async.run(() -> {
            viec.chay();
            return true;
        }, new Async.Callback<Boolean>() {
            @Override
            public void onSuccess(Boolean ok) {
                setResult(RESULT_OK);
                Snackbar.make(binding.getRoot(), thanhCong, Snackbar.LENGTH_LONG).show();
                tai();
            }

            @Override
            public void onError(Exception error) {
                dangTai(false);
                if (!Ui.hetPhien(ContractDetailActivity.this, error)) {
                    Snackbar.make(binding.getRoot(), ApiException.thongBao(error), Snackbar.LENGTH_LONG).show();
                    tai();
                }
            }
        });
    }

    private void dangTai(boolean loading) {
        binding.progress.setVisibility(loading ? View.VISIBLE : View.INVISIBLE);
        binding.btnHanhDong.setEnabled(!loading);
        binding.btnThayPdf.setEnabled(!loading);
    }
}
