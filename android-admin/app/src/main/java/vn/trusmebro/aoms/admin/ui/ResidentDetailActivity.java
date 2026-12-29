package vn.trusmebro.aoms.admin.ui;

import android.content.Context;
import android.content.Intent;
import android.os.Bundle;
import android.text.TextUtils;
import android.view.View;
import android.widget.TextView;

import androidx.activity.EdgeToEdge;
import androidx.activity.result.ActivityResultLauncher;
import androidx.activity.result.contract.ActivityResultContracts;
import androidx.appcompat.app.AppCompatActivity;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.billing.CongNo;
import vn.trusmebro.aoms.admin.billing.NguoiO;
import vn.trusmebro.aoms.admin.data.ApartmentRepository;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.BillingRepository;
import vn.trusmebro.aoms.admin.databinding.ActivityResidentDetailBinding;
import vn.trusmebro.aoms.admin.databinding.ItemCardBinding;
import vn.trusmebro.aoms.admin.model.HoaDon;
import vn.trusmebro.aoms.admin.model.ThanhToan;

/** One resident: contact, apartments, invoices not paid yet and every payment they have sent. */
public class ResidentDetailActivity extends AppCompatActivity {
    private static final String EXTRA_ID = "nguoiDungId";

    private ActivityResidentDetailBinding binding;
    private int nguoiDungId;
    private final ActivityResultLauncher<Intent> moHoaDon = registerForActivityResult(
            new ActivityResultContracts.StartActivityForResult(), result -> tai());

    private static final class DuLieu {
        NguoiO nguoi;
        List<ThanhToan> thanhToan;
        Map<Integer, HoaDon> hoaDon;
    }

    static Intent intent(Context context, int nguoiDungId) {
        return new Intent(context, ResidentDetailActivity.class).putExtra(EXTRA_ID, nguoiDungId);
    }

    /** "A-101 (Chủ sở hữu), B-202 (Người thuê)". */
    static String canHo(Context context, NguoiO nguoi) {
        List<String> can = new ArrayList<>();
        for (Map.Entry<String, String> e : nguoi.canHo.entrySet()) {
            can.add(context.getString(R.string.can_vai_tro, e.getKey(), context.getString(
                    "CHU_SO_HUU".equals(e.getValue()) ? R.string.chu_so_huu : R.string.nguoi_thue)));
        }
        return TextUtils.join(", ", can);
    }

    static String no(Context context, NguoiO nguoi) {
        return nguoi.thangNo.isEmpty() ? context.getString(R.string.khong_con_no)
                : Ui.dong(context.getString(R.string.thang_chua_dong, nguoi.thangNo.size(),
                PaymentsFragment.danhSachThang(nguoi.thangNo)), Ui.tien(nguoi.tongNo));
    }

    static void nhanNo(TextView pill, NguoiO nguoi) {
        pill.setVisibility(nguoi.thangNo.isEmpty() ? View.GONE : View.VISIBLE);
        if (nguoi.noTrenNguong()) {
            Ui.nhan(pill, pill.getContext().getString(R.string.no_tren_nguong, CongNo.NGUONG_THANG),
                    R.color.status_bad_bg, R.color.status_bad_fg);
        } else {
            Ui.nhan(pill, pill.getContext().getString(R.string.dang_no), R.color.status_warn_bg, R.color.status_warn_fg);
        }
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        EdgeToEdge.enable(this);
        super.onCreate(savedInstanceState);
        binding = ActivityResidentDetailBinding.inflate(getLayoutInflater());
        setContentView(binding.getRoot());
        Ui.padSystemBars(binding.getRoot());
        binding.toolbar.setNavigationOnClickListener(v -> finish());
        binding.txtTrangThai.setOnClickListener(v -> tai());
        nguoiDungId = getIntent().getIntExtra(EXTRA_ID, 0);
        tai();
    }

    private void tai() {
        binding.progress.setVisibility(View.VISIBLE);
        binding.txtTrangThai.setVisibility(View.GONE);
        ApartmentRepository apartments = new ApartmentRepository(this);
        BillingRepository billing = new BillingRepository(this);
        Async.run(() -> {
            DuLieu duLieu = new DuLieu();
            for (NguoiO nguoi : NguoiO.gom(apartments.danhSach(), billing.congNo())) {
                if (nguoi.thongTin.id == nguoiDungId) {
                    duLieu.nguoi = nguoi;
                }
            }
            duLieu.thanhToan = billing.thanhToanCuaNguoi(nguoiDungId);
            duLieu.hoaDon = billing.tatCaHoaDon();
            return duLieu;
        }, new Async.Callback<DuLieu>() {
            @Override
            public void onSuccess(DuLieu result) {
                binding.progress.setVisibility(View.INVISIBLE);
                if (result.nguoi == null) { // moved out while the list was open
                    baoLoi(getString(R.string.khong_con_o_day));
                } else {
                    hien(result);
                }
            }

            @Override
            public void onError(Exception error) {
                binding.progress.setVisibility(View.INVISIBLE);
                if (!Ui.hetPhien(ResidentDetailActivity.this, error)) {
                    baoLoi(getString(R.string.cham_thu_lai, ApiException.thongBao(error)));
                }
            }
        });
    }

    private void baoLoi(String message) {
        binding.noiDung.setVisibility(View.GONE);
        binding.txtTrangThai.setText(message);
        binding.txtTrangThai.setVisibility(View.VISIBLE);
    }

    private void hien(DuLieu duLieu) {
        NguoiO nguoi = duLieu.nguoi;
        binding.noiDung.setVisibility(View.VISIBLE);
        binding.txtTen.setText(nguoi.thongTin.hoTen);
        nhanNo(binding.txtNhan, nguoi);
        binding.txtLienHe.setText(Ui.dong(canHo(this, nguoi), nguoi.thongTin.sdt, nguoi.thongTin.email));
        LienHe.gan(binding.lienHe, nguoi.thongTin.sdt);
        binding.txtNo.setText(no(this, nguoi));

        binding.dsChuaDong.removeAllViews();
        binding.nhanChuaDong.setVisibility(nguoi.chuaDong.isEmpty() ? View.GONE : View.VISIBLE);
        for (HoaDon hd : nguoi.chuaDong) {
            ItemCardBinding the = the(binding.dsChuaDong, hd, hd.id);
            the.txtChiTiet.setText(Ui.tien(hd.tongTien));
            the.txtPhu.setText(getString(R.string.han_nop_x, Ui.ngayTuServer(hd.hanNop)));
            if ("QUA_HAN".equals(hd.trangThai)) {
                the.txtNhan.setVisibility(View.VISIBLE);
                Ui.nhan(the.txtNhan, getString(R.string.qua_han), R.color.status_bad_bg, R.color.status_bad_fg);
            } else {
                Ui.nhanHoaDon(the.txtNhan, hd.trangThai);
            }
        }

        binding.dsDaNop.removeAllViews();
        binding.txtChuaNop.setVisibility(duLieu.thanhToan.isEmpty() ? View.VISIBLE : View.GONE);
        for (ThanhToan tt : duLieu.thanhToan) {
            ItemCardBinding the = the(binding.dsDaNop, duLieu.hoaDon.get(tt.hoaDonId), tt.hoaDonId);
            the.txtChiTiet.setText(Ui.dong(Ui.tien(tt.soTien),
                    tt.thanhToanGiaLap ? getString(R.string.giao_dich_gia_lap) : null));
            the.txtPhu.setText(getString(R.string.gui_luc, Ui.thoiGianTuServer(tt.taoLuc)));
            // Cash waits as CHO_XAC_NHAN; for the manager both mean "to be approved".
            Ui.nhanDuyet(the.txtNhan, "CHO_XAC_NHAN".equals(tt.trangThai) ? "CHO_DUYET" : tt.trangThai);
        }
    }

    /** A card titled with the invoice's apartment and month that opens the invoice. */
    private ItemCardBinding the(android.view.ViewGroup khung, HoaDon hd, int hoaDonId) {
        ItemCardBinding the = ItemCardBinding.inflate(getLayoutInflater(), khung, true);
        the.txtTieuDe.setText(hd == null ? getString(R.string.hoa_don_so, hoaDonId)
                : getString(R.string.hoa_don_tieu_de, hd.maCanHo, Ui.thang(hd.thang)));
        the.getRoot().setOnClickListener(v -> moHoaDon.launch(InvoiceDetailActivity.intent(this, hoaDonId)));
        return the;
    }
}
