package vn.trusmebro.aoms.admin.ui;

import android.content.Context;
import android.content.Intent;
import android.os.Bundle;
import android.view.MenuItem;
import android.view.View;

import androidx.activity.EdgeToEdge;
import androidx.appcompat.app.AppCompatActivity;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.BillingRepository;
import vn.trusmebro.aoms.admin.databinding.ActivityInvoiceDetailBinding;
import vn.trusmebro.aoms.admin.databinding.ItemFeeLineBinding;
import vn.trusmebro.aoms.admin.model.HoaDon;

/** One invoice: its fee lines (GET /api/hoa-don/:id) and, once paid and approved, its receipt. */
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

        binding.dsKhoan.removeAllViews();
        for (HoaDon.ChiTiet dong : hd.chiTiet) {
            ItemFeeLineBinding item = ItemFeeLineBinding.inflate(getLayoutInflater(), binding.dsKhoan, true);
            item.txtTen.setText(dong.tenKhoan);
            item.txtCach.setText(getString(R.string.so_nhan_don_gia, Ui.so(dong.soLuong), Ui.tien(dong.donGia)));
            item.txtThanhTien.setText(Ui.tien(dong.thanhTien));
        }

        HoaDon.BienLai bl = duLieu.bienLai;
        binding.txtBienLai.setText(bl == null ? getString(R.string.chua_co_bien_lai)
                : getString(R.string.bien_lai_noi_dung, bl.soBienLai, Ui.tien(bl.soTien), Ui.thoiGianTuServer(bl.phatHanhLuc)));

        MenuItem chiaSe = binding.toolbar.getMenu().findItem(R.id.action_chia_se);
        chiaSe.setVisible(true);
        chiaSe.setOnMenuItemClickListener(item -> {
            chiaSe(duLieu);
            return true;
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
            noiDung += "\n\n" + getString(R.string.bien_lai_noi_dung, bl.soBienLai, Ui.tien(bl.soTien),
                    Ui.thoiGianTuServer(bl.phatHanhLuc));
        }
        Intent gui = new Intent(Intent.ACTION_SEND)
                .setType("text/plain")
                .putExtra(Intent.EXTRA_SUBJECT, getString(R.string.hoa_don_tieu_de, hd.maCanHo, Ui.thang(hd.thang)))
                .putExtra(Intent.EXTRA_TEXT, noiDung);
        startActivity(Intent.createChooser(gui, getString(R.string.chia_se_hoa_don_qua)));
    }
}
