package vn.trusmebro.aoms.admin.ui;

import android.content.Context;
import android.content.Intent;
import android.os.Bundle;
import android.view.MenuItem;
import android.view.View;

import androidx.activity.EdgeToEdge;
import androidx.appcompat.app.AppCompatActivity;

import com.google.android.material.dialog.MaterialAlertDialogBuilder;
import com.google.android.material.snackbar.Snackbar;

import java.math.BigDecimal;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.billing.KiemTra;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.BillingRepository;
import vn.trusmebro.aoms.admin.databinding.ActivityInvoiceDetailBinding;
import vn.trusmebro.aoms.admin.databinding.DialogExtraFeeBinding;
import vn.trusmebro.aoms.admin.databinding.ItemFeeLineBinding;
import vn.trusmebro.aoms.admin.model.HoaDon;

/**
 * One invoice: its fee lines (GET /api/hoa-don/:id) and, once paid and approved, its receipt. While it is
 * unpaid the manager can add a fee for a service only this apartment used, or remove one added before.
 */
public class InvoiceDetailActivity extends AppCompatActivity {
    private static final String EXTRA_ID = "hoaDonId";

    private ActivityInvoiceDetailBinding binding;
    private int hoaDonId;

    private static final class DuLieu {
        final HoaDon hoaDon;
        final HoaDon.BienLai bienLai;

        DuLieu(HoaDon hoaDon, HoaDon.BienLai bienLai) {
            this.hoaDon = hoaDon;
            this.bienLai = bienLai;
        }
    }

    static Intent intent(Context context, int hoaDonId) {
        return new Intent(context, InvoiceDetailActivity.class).putExtra(EXTRA_ID, hoaDonId);
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        EdgeToEdge.enable(this);
        super.onCreate(savedInstanceState);
        binding = ActivityInvoiceDetailBinding.inflate(getLayoutInflater());
        setContentView(binding.getRoot());
        Ui.padSystemBars(binding.getRoot());
        binding.toolbar.setNavigationOnClickListener(v -> finish());
        binding.txtTrangThai.setOnClickListener(v -> tai());
        binding.btnThemKhoan.setOnClickListener(v -> nhapKhoan());
        hoaDonId = getIntent().getIntExtra(EXTRA_ID, 0);
        tai();
    }

    private void tai() {
        binding.progress.setVisibility(View.VISIBLE);
        binding.txtTrangThai.setVisibility(View.GONE);
        BillingRepository billing = new BillingRepository(this);
        Async.run(() -> {
            HoaDon hoaDon = billing.chiTietHoaDon(hoaDonId);
            // Only approved payments produce a receipt; skip the call otherwise.
            HoaDon.BienLai bienLai = "DA_THANH_TOAN".equals(hoaDon.trangThai) ? billing.bienLai(hoaDonId) : null;
            return new DuLieu(hoaDon, bienLai);
        }, new Async.Callback<DuLieu>() {
            @Override
            public void onSuccess(DuLieu result) {
                binding.progress.setVisibility(View.INVISIBLE);
                hien(result);
            }

            @Override
            public void onError(Exception error) {
                binding.progress.setVisibility(View.INVISIBLE);
                if (!Ui.hetPhien(InvoiceDetailActivity.this, error)) {
                    binding.noiDung.setVisibility(View.GONE);
                    binding.txtTrangThai.setText(getString(R.string.cham_thu_lai, ApiException.thongBao(error)));
                    binding.txtTrangThai.setVisibility(View.VISIBLE);
                }
            }
        });
    }

    private void hien(DuLieu duLieu) {
        HoaDon hd = duLieu.hoaDon;
        binding.noiDung.setVisibility(View.VISIBLE);
        binding.txtTieuDe.setText(getString(R.string.hoa_don_tieu_de, hd.maCanHo, Ui.thang(hd.thang)));
        Ui.nhanHoaDon(binding.txtNhan, hd.trangThai);
        binding.txtTongTien.setText(Ui.tien(hd.tongTien));
        binding.txtThongTin.setText(getString(R.string.toa_han_nop, hd.tenToaNha, Ui.ngayTuServer(hd.hanNop)));

        // The amount is fixed once a resident starts paying, and an overdue invoice already carries a penalty.
        boolean suaDuoc = "CHUA_THANH_TOAN".equals(hd.trangThai);
        binding.btnThemKhoan.setVisibility(suaDuoc ? View.VISIBLE : View.GONE);
        binding.dsKhoan.removeAllViews();
        for (HoaDon.ChiTiet dong : hd.chiTiet) {
            ItemFeeLineBinding item = ItemFeeLineBinding.inflate(getLayoutInflater(), binding.dsKhoan, true);
            item.txtTen.setText(dong.tenKhoan);
            item.txtCach.setText(getString(R.string.so_nhan_don_gia, Ui.so(dong.soLuong), Ui.tien(dong.donGia)));
            item.txtThanhTien.setText(Ui.tien(dong.thanhTien));
            if (suaDuoc && "PHI_PHAT_SINH".equals(dong.loaiDong)) {
                item.btnXoa.setVisibility(View.VISIBLE);
                item.btnXoa.setContentDescription(getString(R.string.xoa_khoan_x, dong.tenKhoan));
                item.btnXoa.setOnClickListener(v -> xacNhanXoa(dong));
            }
        }

        HoaDon.BienLai bl = duLieu.bienLai;
        binding.txtBienLai.setText(bl == null ? getString(R.string.chua_co_bien_lai)
                : Ui.dong(bl.thanhToanGiaLap ? getString(R.string.giao_dich_gia_lap) : null,
                    getString(R.string.bien_lai_noi_dung, bl.soBienLai, Ui.tien(bl.soTien), Ui.thoiGianTuServer(bl.phatHanhLuc))));

        MenuItem chiaSe = binding.toolbar.getMenu().findItem(R.id.action_chia_se);
        chiaSe.setVisible(true);
        chiaSe.setOnMenuItemClickListener(item -> {
            chiaSe(duLieu);
            return true;
        });
    }

    private void nhapKhoan() {
        DialogExtraFeeBinding form = DialogExtraFeeBinding.inflate(getLayoutInflater());
        form.layoutSoLuong.getEditText().setText("1");
        Ui.xoaLoiKhiSua(form.layoutTen, form.layoutSoLuong, form.layoutDonGia);
        Ui.hopThoaiForm(this, getString(R.string.them_khoan_phat_sinh), form.getRoot(), R.string.them, dialog -> {
            String ten = Ui.chu(form.layoutTen);
            String soLuong = Ui.chu(form.layoutSoLuong);
            String donGia = Ui.chu(form.layoutDonGia);
            form.layoutTen.setError(KiemTra.batBuoc(ten, "Tên khoản", 100));
            form.layoutSoLuong.setError(KiemTra.soDuong(soLuong, "số lượng", 9_999));
            form.layoutDonGia.setError(KiemTra.soDuong(donGia, "đơn giá", 100_000_000));
            if (!Ui.hopLe(form.layoutTen, form.layoutSoLuong, form.layoutDonGia)) {
                return false;
            }
            luu(billing -> billing.themKhoanPhatSinh(hoaDonId, ten, new BigDecimal(soLuong), new BigDecimal(donGia)),
                    getString(R.string.da_them_x, ten));
            return true;
        });
    }

    private void xacNhanXoa(HoaDon.ChiTiet dong) {
        new MaterialAlertDialogBuilder(this)
                .setTitle(getString(R.string.xoa_khoan_hoi, dong.tenKhoan))
                .setMessage(getString(R.string.xoa_khoan_mo_ta, Ui.tien(dong.thanhTien)))
                .setNegativeButton(R.string.huy, null)
                .setPositiveButton(R.string.xoa, (dialog, which) -> luu(
                        billing -> billing.xoaKhoanPhatSinh(hoaDonId, dong.id), getString(R.string.da_xoa_x, dong.tenKhoan)))
                .show();
    }

    private interface ThaoTac {
        void chay(BillingRepository billing) throws Exception;
    }

    /** Sends one change, then reloads the invoice so the lines and total come from the backend. */
    private void luu(ThaoTac thaoTac, String thanhCong) {
        binding.progress.setVisibility(View.VISIBLE);
        binding.btnThemKhoan.setEnabled(false);
        BillingRepository billing = new BillingRepository(this);
        Async.run(() -> {
            thaoTac.chay(billing);
            return null;
        }, new Async.Callback<Object>() {
            @Override
            public void onSuccess(Object result) {
                binding.btnThemKhoan.setEnabled(true);
                Snackbar.make(binding.getRoot(), thanhCong, Snackbar.LENGTH_LONG).show();
                tai();
            }

            @Override
            public void onError(Exception error) {
                binding.progress.setVisibility(View.INVISIBLE);
                binding.btnThemKhoan.setEnabled(true);
                if (!Ui.hetPhien(InvoiceDetailActivity.this, error)) {
                    // The invoice is on screen, so 404 on adding means the server has no such route yet.
                    boolean backendCu = error instanceof ApiException && ((ApiException) error).status == 404;
                    Snackbar.make(binding.getRoot(), backendCu ? getString(R.string.may_chu_chua_co_khoan_phat_sinh)
                            : ApiException.thongBao(error), Snackbar.LENGTH_LONG).show();
                }
            }
        });
    }

    /** Lab A5 NC4 in reverse: send the invoice as plain text to any app that accepts ACTION_SEND (Zalo, Gmail…). */
    private void chiaSe(DuLieu duLieu) {
        HoaDon hd = duLieu.hoaDon;
        StringBuilder dong = new StringBuilder();
        for (HoaDon.ChiTiet ct : hd.chiTiet) {
            dong.append(getString(R.string.chia_se_dong, ct.tenKhoan, Ui.so(ct.soLuong), Ui.tien(ct.donGia),
                    Ui.tien(ct.thanhTien))).append('\n');
        }
        String noiDung = getString(R.string.chia_se_hoa_don, hd.maCanHo, Ui.thang(hd.thang), hd.tenToaNha,
                Ui.ngayTuServer(hd.hanNop), binding.txtNhan.getText(), dong, Ui.tien(hd.tongTien));
        if (duLieu.bienLai != null) {
            HoaDon.BienLai bl = duLieu.bienLai;
            noiDung += "\n\n" + Ui.dong(bl.thanhToanGiaLap ? getString(R.string.giao_dich_gia_lap) : null,
                    getString(R.string.bien_lai_noi_dung, bl.soBienLai, Ui.tien(bl.soTien),
                    Ui.thoiGianTuServer(bl.phatHanhLuc)));
        }
        Intent gui = new Intent(Intent.ACTION_SEND)
                .setType("text/plain")
                .putExtra(Intent.EXTRA_SUBJECT, getString(R.string.hoa_don_tieu_de, hd.maCanHo, Ui.thang(hd.thang)))
                .putExtra(Intent.EXTRA_TEXT, noiDung);
        startActivity(Intent.createChooser(gui, getString(R.string.chia_se_hoa_don_qua)));
    }
}
