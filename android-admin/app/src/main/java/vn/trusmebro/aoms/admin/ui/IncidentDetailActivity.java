package vn.trusmebro.aoms.admin.ui;

import android.content.Context;
import android.content.Intent;
import android.graphics.Bitmap;
import android.graphics.Typeface;
import android.os.Bundle;
import android.text.InputType;
import android.view.View;

import androidx.activity.EdgeToEdge;
import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;

import com.google.android.material.color.MaterialColors;
import com.google.android.material.dialog.MaterialAlertDialogBuilder;
import com.google.android.material.snackbar.Snackbar;

import java.util.List;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.ImageRepository;
import vn.trusmebro.aoms.admin.data.IncidentRepository;
import vn.trusmebro.aoms.admin.data.Session;
import vn.trusmebro.aoms.admin.databinding.ActivityIncidentDetailBinding;
import vn.trusmebro.aoms.admin.databinding.DialogFieldBinding;
import vn.trusmebro.aoms.admin.databinding.ItemBuocBinding;
import vn.trusmebro.aoms.admin.databinding.ItemHistoryBinding;
import vn.trusmebro.aoms.admin.model.NguoiDung;
import vn.trusmebro.aoms.admin.model.SuCo;

/**
 * One incident with its history. The single action button depends on role and status
 * ({@link SuCo#hanhDong}): manager accepts then assigns, technician starts then finishes.
 */
public class IncidentDetailActivity extends AppCompatActivity {
    private static final String EXTRA_ID = "suCoId";

    private ActivityIncidentDetailBinding binding;
    private IncidentRepository repository;
    private String vaiTro;
    private int suCoId;
    private SuCo suCo;

    static Intent intent(Context context, int suCoId) {
        return new Intent(context, IncidentDetailActivity.class).putExtra(EXTRA_ID, suCoId);
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        EdgeToEdge.enable(this);
        super.onCreate(savedInstanceState);
        binding = ActivityIncidentDetailBinding.inflate(getLayoutInflater());
        setContentView(binding.getRoot());
        Ui.padSystemBars(binding.getRoot());
        binding.toolbar.setNavigationOnClickListener(v -> finish());

        suCoId = getIntent().getIntExtra(EXTRA_ID, 0);
        vaiTro = new Session(this).vaiTro();
        repository = new IncidentRepository(this);
        binding.btnHanhDong.setOnClickListener(v -> batDauHanhDong());
        binding.txtTrangThai.setOnClickListener(v -> tai());
        tai();
    }

    private void tai() {
        dangTai(true);
        binding.txtTrangThai.setVisibility(View.GONE);
        Async.run(() -> repository.chiTiet(suCoId), new Async.Callback<SuCo>() {
            @Override
            public void onSuccess(SuCo result) {
                dangTai(false);
                suCo = result;
                hien();
            }

            @Override
            public void onError(Exception error) {
                dangTai(false);
                if (!Ui.hetPhien(IncidentDetailActivity.this, error)) {
                    binding.noiDung.setVisibility(View.GONE);
                    binding.txtTrangThai.setText(getString(R.string.cham_thu_lai, ApiException.thongBao(error)));
                    binding.txtTrangThai.setVisibility(View.VISIBLE);
                }
            }
        });
    }

    private void hien() {
        binding.noiDung.setVisibility(View.VISIBLE);
        binding.txtTieuDe.setText(suCo.tieuDe);
        Ui.nhanSuCo(binding.txtNhan, suCo.trangThai);
        hienBuoc();
        binding.txtMoTa.setText(suCo.moTa);
        StringBuilder info = new StringBuilder(getString(R.string.su_co_thong_tin, suCo.maCanHo, suCo.tenToaNha,
                suCo.danhMuc == null ? getString(R.string.khong_ghi) : suCo.danhMuc, suCo.nguoiTao,
                suCo.tenNhanVien == null ? getString(R.string.chua_phan_cong)
                        : getString(R.string.ky_thuat_ten, suCo.tenNhanVien, suCo.nhanVienId),
                Ui.thoiGianTuServer(suCo.taoLuc)));
        if (suCo.viTri != null) {
            info.append(getString(R.string.vi_tri_x, SuCo.nhanViTri(suCo.viTri)));
        }
        if (suCo.hoanTatLuc != null) {
            info.append(getString(R.string.hoan_tat_luc, Ui.thoiGianTuServer(suCo.hoanTatLuc)));
        }
        if (suCo.danhGia != null) {
            info.append(getString(R.string.danh_gia_x, suCo.danhGia.diem))
                    .append(suCo.danhGia.nhanXet == null ? "" : " – " + suCo.danhGia.nhanXet);
        }
        binding.txtThongTin.setText(info);
        hienAnh();

        SuCo.HanhDong hanhDong = SuCo.hanhDong(vaiTro, suCo.trangThai);
        binding.btnHanhDong.setVisibility(hanhDong == null ? View.GONE : View.VISIBLE);
        if (hanhDong != null) {
            binding.btnHanhDong.setText(nhan(hanhDong));
        }

        binding.dsLichSu.removeAllViews();
        for (SuCo.LichSu buoc : suCo.lichSu) {
            ItemHistoryBinding item = ItemHistoryBinding.inflate(getLayoutInflater(), binding.dsLichSu, true);
            item.txtTieuDe.setText(Ui.cham(SuCo.nhanHanhDong(buoc.hanhDong), buoc.nguoiDung));
            String chiTiet = Ui.thoiGianTuServer(buoc.taoLuc);
            if (buoc.trangThaiMoi != null && !buoc.trangThaiMoi.equals(buoc.trangThaiCu)) {
                chiTiet += " · " + (buoc.trangThaiCu == null ? "" : SuCo.nhanTrangThai(buoc.trangThaiCu) + " → ")
                        + SuCo.nhanTrangThai(buoc.trangThaiMoi);
            }
            if (buoc.ghiChu != null && !buoc.ghiChu.isEmpty()) {
                chiTiet += "\n" + buoc.ghiChu;
            }
            item.txtChiTiet.setText(chiTiet);
            item.duongNoi.setVisibility(binding.dsLichSu.getChildCount() == suCo.lichSu.size() ? View.INVISIBLE : View.VISIBLE);
        }
    }

    /** Parcel-style tracker: a tick on every step reached, a number on those still to come. */
    private void hienBuoc() {
        String[] ten = getResources().getStringArray(R.array.buoc_su_co);
        int den = SuCo.buoc(suCo.trangThai);
        int xong = MaterialColors.getColor(binding.dsBuoc, androidx.appcompat.R.attr.colorPrimary);
        int chua = MaterialColors.getColor(binding.dsBuoc, com.google.android.material.R.attr.colorOutlineVariant);
        binding.dsBuoc.removeAllViews();
        for (int i = 0; i < ten.length; i++) {
            ItemBuocBinding buoc = ItemBuocBinding.inflate(getLayoutInflater(), binding.dsBuoc, true);
            buoc.getRoot().setImportantForAccessibility(View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS);
            buoc.txtSo.setText(String.valueOf(i + 1));
            buoc.imgXong.setVisibility(i <= den ? View.VISIBLE : View.GONE);
            buoc.txtTen.setText(ten[i]);
            buoc.txtTen.setTypeface(null, i == den ? Typeface.BOLD : Typeface.NORMAL);
            buoc.noiTruoc.setBackgroundColor(i <= den ? xong : chua);
            buoc.noiTruoc.setVisibility(i == 0 ? View.INVISIBLE : View.VISIBLE);
            buoc.noiSau.setBackgroundColor(i < den ? xong : chua);
            buoc.noiSau.setVisibility(i == ten.length - 1 ? View.INVISIBLE : View.VISIBLE);
        }
        binding.dsBuoc.setContentDescription(getString(R.string.buoc_x_tren_y, den + 1, ten.length, ten[den]));
    }

    /** The photo loads on its own, so a slow or missing file never blocks the incident itself. */
    private void hienAnh() {
        String path = suCo.anhUrl;
        if (path == null) {
            binding.imgAnh.setVisibility(View.GONE);
            binding.txtAnh.setVisibility(View.GONE);
            return;
        }
        if (binding.imgAnh.getVisibility() == View.VISIBLE) {
            return; // already shown; the list below was only refreshed
        }
        binding.txtAnh.setOnClickListener(null);
        binding.txtAnh.setText(R.string.dang_tai_anh);
        binding.txtAnh.setVisibility(View.VISIBLE);
        Async.run(() -> ImageRepository.tai(this, path), new Async.Callback<Bitmap>() {
            @Override
            public void onSuccess(Bitmap anh) {
                binding.txtAnh.setVisibility(View.GONE);
                binding.imgAnh.setImageBitmap(anh);
                binding.imgAnh.setVisibility(View.VISIBLE);
                binding.imgAnh.setOnClickListener(v ->
                        ImageDialog.mo(IncidentDetailActivity.this, anh, getString(R.string.anh_su_co)));
            }

            @Override
            public void onError(Exception error) {
                if (!Ui.hetPhien(IncidentDetailActivity.this, error)) {
                    binding.txtAnh.setText(getString(R.string.cham_thu_lai, ApiException.thongBao(error)));
                    binding.txtAnh.setOnClickListener(v -> hienAnh());
                }
            }
        });
    }

    private String nhan(SuCo.HanhDong hanhDong) {
        switch (hanhDong) {
            case TIEP_NHAN:
                return getString(R.string.tiep_nhan);
            case PHAN_CONG:
                return getString(suCo.nhanVienId == null ? R.string.phan_cong : R.string.phan_cong_lai);
            case BAT_DAU:
                return getString(R.string.bat_dau_xu_ly);
            default:
                return getString(R.string.hoan_tat);
        }
    }

    private void batDauHanhDong() {
        SuCo.HanhDong hanhDong = SuCo.hanhDong(vaiTro, suCo.trangThai);
        if (hanhDong == SuCo.HanhDong.TIEP_NHAN) {
            xacNhan(R.string.tiep_nhan_hoi, R.string.tiep_nhan_mo_ta,
                    () -> repository.tiepNhan(suCoId), getString(R.string.da_tiep_nhan_su_co));
        } else if (hanhDong == SuCo.HanhDong.BAT_DAU) {
            xacNhan(R.string.bat_dau_xu_ly_hoi, R.string.bat_dau_xu_ly_mo_ta,
                    () -> repository.capNhatTrangThai(suCoId, SuCo.DANG_XU_LY, null), getString(R.string.da_chuyen_dang_xu_ly));
        } else if (hanhDong == SuCo.HanhDong.PHAN_CONG) {
            phanCong();
        } else if (hanhDong == SuCo.HanhDong.HOAN_TAT) {
            hoanTat();
        }
    }

    private interface Viec {
        void chay() throws Exception;
    }

    private void xacNhan(int tieuDe, int moTa, Viec viec, String thanhCong) {
        new MaterialAlertDialogBuilder(this)
                .setTitle(tieuDe)
                .setMessage(moTa)
                .setNegativeButton(R.string.huy, null)
                .setPositiveButton(R.string.xac_nhan, (d, w) -> thucHien(viec, thanhCong, null))
                .show();
    }

    /** Loads the technicians, then assigns the one tapped. */
    private void phanCong() {
        dangTai(true);
        Async.run(repository::kyThuat, new Async.Callback<List<NguoiDung>>() {
            @Override
            public void onSuccess(List<NguoiDung> kyThuat) {
                if (isFinishing()) {
                    return; // user left while loading; showing a dialog on a finished activity crashes
                }
                dangTai(false);
                chonKyThuat(kyThuat);
            }

            @Override
            public void onError(Exception error) {
                dangTai(false);
                if (!Ui.hetPhien(IncidentDetailActivity.this, error)) {
                    Snackbar.make(binding.getRoot(), ApiException.thongBao(error), Snackbar.LENGTH_LONG).show();
                }
            }
        });
    }

    private void chonKyThuat(List<NguoiDung> kyThuat) {
        MaterialAlertDialogBuilder hop = new MaterialAlertDialogBuilder(this)
                .setTitle(R.string.chon_ky_thuat)
                .setNegativeButton(R.string.huy, null);
        if (kyThuat.isEmpty()) {
            hop.setMessage(R.string.chua_co_ky_thuat).show();
            return;
        }
        String[] ten = new String[kyThuat.size()];
        for (int i = 0; i < ten.length; i++) {
            NguoiDung nguoi = kyThuat.get(i);
            ten[i] = Ui.dong(nguoi.hoTen, Ui.cham(nguoi.sdt, nguoi.soSuCoDangXuLy == null ? null
                    : getString(R.string.dang_lam_x_viec, nguoi.soSuCoDangXuLy),
                    suCo.nhanVienId != null && suCo.nhanVienId == nguoi.id ? getString(R.string.dang_phu_trach) : null));
        }
        hop.setItems(ten, (d, viTri) -> {
            NguoiDung nguoi = kyThuat.get(viTri);
            thucHien(() -> repository.phanCong(suCoId, nguoi.id), getString(R.string.da_phan_cong_x, nguoi.hoTen), null);
        }).show();
    }

    private void hoanTat() {
        DialogFieldBinding form = DialogFieldBinding.inflate(getLayoutInflater());
        form.layoutO.setHint(R.string.ghi_chu);
        form.layoutO.setCounterEnabled(true);
        form.layoutO.setCounterMaxLength(1000);
        form.edtO.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE
                | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        Ui.hopThoaiForm(this, getString(R.string.hoan_tat_hoi), form.getRoot(), R.string.hoan_tat, dialog -> {
            String ghiChu = Ui.chu(form.layoutO);
            form.layoutO.setError(ghiChu.length() > 1000 ? getString(R.string.toi_da_ky_tu, 1000) : null);
            if (!Ui.hopLe(form.layoutO)) {
                return false;
            }
            thucHien(() -> repository.capNhatTrangThai(suCoId, SuCo.DA_HOAN_TAT, ghiChu.isEmpty() ? null : ghiChu),
                    getString(R.string.da_bao_hoan_tat), dialog);
            return false;
        });
    }

    /** Runs the action, then reloads; a form dialog stays open (with its input) if the backend refuses. */
    private void thucHien(Viec viec, String thanhCong, AlertDialog dialog) {
        dangTai(true);
        if (dialog != null) {
            dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(false);
        }
        Async.run(() -> {
            viec.chay();
            return true;
        }, new Async.Callback<Boolean>() {
            @Override
            public void onSuccess(Boolean ok) {
                if (dialog != null) {
                    dialog.dismiss();
                }
                setResult(RESULT_OK);
                Snackbar.make(binding.getRoot(), thanhCong, Snackbar.LENGTH_LONG).show();
                tai();
            }

            @Override
            public void onError(Exception error) {
                dangTai(false);
                if (Ui.hetPhien(IncidentDetailActivity.this, error)) {
                    return;
                }
                if (dialog != null && dialog.isShowing()) {
                    dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(true);
                    Ui.baoLoi(dialog.findViewById(R.id.layoutO), error);
                } else {
                    Snackbar.make(binding.getRoot(), ApiException.thongBao(error), Snackbar.LENGTH_LONG).show();
                    tai();
                }
            }
        });
    }

    private void dangTai(boolean loading) {
        binding.progress.setVisibility(loading ? View.VISIBLE : View.INVISIBLE);
        binding.btnHanhDong.setEnabled(!loading);
    }
}
