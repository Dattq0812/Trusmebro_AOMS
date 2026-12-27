package vn.trusmebro.aoms.admin.ui;

import android.annotation.SuppressLint;
import android.content.Context;
import android.content.Intent;
import android.os.Bundle;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;

import androidx.activity.EdgeToEdge;
import androidx.activity.result.ActivityResultLauncher;
import androidx.activity.result.contract.ActivityResultContracts;
import androidx.annotation.NonNull;
import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;
import androidx.recyclerview.widget.GridLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.dialog.MaterialAlertDialogBuilder;
import com.google.android.material.snackbar.Snackbar;
import com.google.android.material.tabs.TabLayout;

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
import vn.trusmebro.aoms.admin.data.ContractRepository;
import vn.trusmebro.aoms.admin.databinding.ActivityApartmentDetailBinding;
import vn.trusmebro.aoms.admin.databinding.DialogApartmentBinding;
import vn.trusmebro.aoms.admin.databinding.ItemResidentBinding;
import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.HoaDon;
import vn.trusmebro.aoms.admin.model.HopDong;

/**
 * One apartment. Tab "Cư dân": add a resident or end a stay (with confirmation). Tab "Hóa đơn": the
 * apartment's invoices, each opening its fee lines and receipt. Tab "Hợp đồng": its leases, and drafting a
 * new one. The toolbar edits code, area and building.
 */
public class ApartmentDetailActivity extends AppCompatActivity {
    private static final String EXTRA_ID = "canHoId";

    private ActivityApartmentDetailBinding binding;
    private ApartmentRepository repository;
    private int canHoId;
    private CanHo canHo;
    private int tab;
    private final Adapter adapter = new Adapter();

    /** The invoice total may have changed on the detail screen, so reload when coming back. */
    private final ActivityResultLauncher<Intent> moHoaDon = registerForActivityResult(
            new ActivityResultContracts.StartActivityForResult(), result -> tai());
    private final CardAdapter<HoaDon> hoaDonAdapter = new CardAdapter<>((b, hd) -> {
        b.txtTieuDe.setText(getString(R.string.thang_x, Ui.thang(hd.thang)));
        Ui.nhanHoaDon(b.txtNhan, hd.trangThai);
        b.txtChiTiet.setText(Ui.tien(hd.tongTien));
        b.txtPhu.setText(getString(R.string.han_nop_x, Ui.ngayTuServer(hd.hanNop)));
        b.getRoot().setOnClickListener(v -> moHoaDon.launch(InvoiceDetailActivity.intent(this, hd.id)));
    });

    private final ActivityResultLauncher<Intent> moHopDong = registerForActivityResult(
            new ActivityResultContracts.StartActivityForResult(), result -> {
                if (result.getResultCode() == RESULT_OK) {
                    tai();
                }
            });

    private final ActivityResultLauncher<Intent> taoHopDong = registerForActivityResult(
            new ActivityResultContracts.StartActivityForResult(), result -> {
                if (result.getResultCode() == RESULT_OK) {
                    Snackbar.make(binding.getRoot(), R.string.da_tao_hop_dong, Snackbar.LENGTH_LONG)
                            .setAnchorView(binding.fabThem).show();
                    tai();
                }
            });

    private final CardAdapter<HopDong> hopDongAdapter = new CardAdapter<>((b, hd) -> {
        b.txtTieuDe.setText(hd.maHopDong);
        Ui.nhanHopDong(b.txtNhan, hd.trangThai);
        b.txtChiTiet.setText(Ui.cham(hd.tenNguoiThue, getString(R.string.tien_moi_thang, Ui.tien(hd.tienThue))));
        b.txtPhu.setText(ContractDetailActivity.thoiHan(this, hd));
        b.getRoot().setOnClickListener(v -> moHopDong.launch(ContractDetailActivity.intent(this, hd.id)));
    });

    private final ActivityResultLauncher<Intent> moForm = registerForActivityResult(
            new ActivityResultContracts.StartActivityForResult(), result -> {
                if (result.getResultCode() == RESULT_OK) {
                    // The backend lists only current residents, so say when a future one will show up.
                    String batDau = result.getData() == null ? null
                            : result.getData().getStringExtra(ResidentFormActivity.KET_QUA_BAT_DAU);
                    Snackbar.make(binding.getRoot(), batDau != null && batDau.compareTo(Ui.homNayIso()) > 0
                                    ? getString(R.string.da_them_cu_dan_tu_ngay, Ui.hienNgay(batDau))
                                    : getString(R.string.da_them_cu_dan), Snackbar.LENGTH_LONG)
                            .setAnchorView(binding.fabThem).show();
                    tai();
                }
            });

    private final ActivityResultLauncher<Intent> moThongBao = registerForActivityResult(
            new ActivityResultContracts.StartActivityForResult(), result -> {
                if (result.getResultCode() == RESULT_OK && result.getData() != null) {
                    int soNguoi = result.getData().getIntExtra(NotificationFormActivity.KET_QUA, 0);
                    Snackbar.make(binding.getRoot(), getString(R.string.da_gui_den, soNguoi), Snackbar.LENGTH_LONG)
                            .setAnchorView(binding.fabThem.getVisibility() == View.VISIBLE ? binding.fabThem : null).show();
                }
            });

    /** What one load returns: the apartment with residents, its invoices and its leases. */
    private static final class DuLieu {
        final CanHo canHo;
        final List<HoaDon> hoaDon;
        final List<HopDong> hopDong;

        DuLieu(CanHo canHo, List<HoaDon> hoaDon, List<HopDong> hopDong) {
            this.canHo = canHo;
            this.hoaDon = hoaDon;
            this.hopDong = hopDong;
        }
    }

    static Intent intent(Context context, int canHoId) {
        return new Intent(context, ApartmentDetailActivity.class).putExtra(EXTRA_ID, canHoId);
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        EdgeToEdge.enable(this);
        super.onCreate(savedInstanceState);
        binding = ActivityApartmentDetailBinding.inflate(getLayoutInflater());
        setContentView(binding.getRoot());
        Ui.padSystemBars(binding.getRoot());
        binding.toolbar.setNavigationOnClickListener(v -> finish());
        binding.toolbar.setOnMenuItemClickListener(item -> {
            if (item.getItemId() == R.id.action_sua_can_ho && canHo != null) {
                suaCanHo();
                return true;
            }
            if (item.getItemId() == R.id.action_gui_thong_bao) {
                moThongBao.launch(NotificationFormActivity.choCanHo(this, canHoId));
                return true;
            }
            return false;
        });

        canHoId = getIntent().getIntExtra(EXTRA_ID, 0);
        repository = new ApartmentRepository(this);
        tab = savedInstanceState == null ? 0 : savedInstanceState.getInt("tab");
        binding.recycler.setLayoutManager(new GridLayoutManager(this, Ui.soCot(binding.getRoot())));
        binding.tabs.addTab(binding.tabs.newTab().setText(R.string.tab_cu_dan), tab == 0);
        binding.tabs.addTab(binding.tabs.newTab().setText(R.string.tab_hoa_don_ngan), tab == 1);
        binding.tabs.addTab(binding.tabs.newTab().setText(R.string.hop_dong), tab == 2);
        binding.tabs.addOnTabSelectedListener(new TabLayout.OnTabSelectedListener() {
            @Override
            public void onTabSelected(TabLayout.Tab t) {
                tab = t.getPosition();
                hienTab();
            }

            @Override
            public void onTabUnselected(TabLayout.Tab t) {
            }

            @Override
            public void onTabReselected(TabLayout.Tab t) {
            }
        });
        binding.fabThem.setOnClickListener(v -> {
            if (tab == 2) {
                taoHopDong.launch(ContractFormActivity.intent(this, canHoId));
            } else {
                moForm.launch(ResidentFormActivity.intent(this, canHoId));
            }
        });
        hienTab();
        tai();
    }

    @Override
    protected void onSaveInstanceState(@NonNull Bundle outState) {
        super.onSaveInstanceState(outState);
        outState.putInt("tab", tab);
    }

    private void tai() {
        dangTai(true);
        BillingRepository billing = new BillingRepository(this);
        ContractRepository contracts = new ContractRepository(this);
        Async.run(() -> new DuLieu(repository.chiTiet(canHoId), billing.hoaDonCuaCanHo(canHoId), contracts.cuaCanHo(canHoId)),
                new Async.Callback<DuLieu>() {
                    @Override
                    public void onSuccess(DuLieu result) {
                        dangTai(false);
                        canHo = result.canHo;
                        binding.txtMaCanHo.setText(canHo.maCanHo);
                        binding.txtThongTin.setText(getString(R.string.toa_dien_tich, canHo.tenToaNha, Ui.so(canHo.dienTich)));
                        binding.tabs.getTabAt(0).setText(getString(R.string.tab_dem, getString(R.string.tab_cu_dan), canHo.cuDan.size()));
                        binding.tabs.getTabAt(1).setText(getString(R.string.tab_dem, getString(R.string.tab_hoa_don_ngan), result.hoaDon.size()));
                        binding.tabs.getTabAt(2).setText(getString(R.string.tab_dem, getString(R.string.hop_dong), result.hopDong.size()));
                        adapter.setData(canHo.cuDan);
                        hoaDonAdapter.setData(result.hoaDon);
                        hopDongAdapter.setData(result.hopDong);
                        hienTab();
                    }

                    @Override
                    public void onError(Exception error) {
                        dangTai(false);
                        if (!Ui.hetPhien(ApartmentDetailActivity.this, error)) {
                            hienTrangThai(ApiException.thongBao(error));
                        }
                    }
                });
    }

    private void hienTab() {
        RecyclerView.Adapter<?> dangXem = tab == 0 ? adapter : tab == 1 ? hoaDonAdapter : hopDongAdapter;
        binding.recycler.setAdapter(dangXem);
        binding.fabThem.setVisibility(tab == 1 ? View.GONE : View.VISIBLE);
        binding.fabThem.setText(tab == 2 ? R.string.tao_hop_dong : R.string.them_cu_dan);
        if (canHo == null) {
            return;
        }
        hienTrangThai(dangXem.getItemCount() > 0 ? null : getString(tab == 0 ? R.string.chua_co_cu_dan
                : tab == 1 ? R.string.chua_co_hoa_don : R.string.chua_co_hop_dong));
    }

    /** Edit code, area or building; only changed fields are sent. Buildings come from the apartment list. */
    private void suaCanHo() {
        dangTai(true);
        Async.run(() -> repository.danhSach(), new Async.Callback<List<CanHo>>() {
            @Override
            public void onSuccess(List<CanHo> tatCa) {
                if (isFinishing()) {
                    return; // user left while loading; showing a dialog on a finished activity crashes
                }
                dangTai(false);
                Map<String, Integer> toaNha = new LinkedHashMap<>();
                for (CanHo item : tatCa) {
                    toaNha.put(item.tenToaNha, item.toaNhaId);
                }
                moHopThoaiSua(toaNha);
            }

            @Override
            public void onError(Exception error) {
                dangTai(false);
                if (!Ui.hetPhien(ApartmentDetailActivity.this, error)) {
                    Snackbar.make(binding.getRoot(), ApiException.thongBao(error), Snackbar.LENGTH_LONG).show();
                }
            }
        });
    }

    private void moHopThoaiSua(Map<String, Integer> toaNha) {
        DialogApartmentBinding form = DialogApartmentBinding.inflate(getLayoutInflater());
        form.edtToaNha.setSimpleItems(toaNha.keySet().toArray(new String[0]));
        form.edtToaNha.setText(canHo.tenToaNha, false);
        form.edtMaCanHo.setText(canHo.maCanHo);
        form.edtDienTich.setText(canHo.dienTich.stripTrailingZeros().toPlainString());
        Ui.xoaLoiKhiSua(form.layoutMaCanHo, form.layoutDienTich);
        Ui.hopThoaiForm(this, getString(R.string.sua_can_ho), form.getRoot(), R.string.luu, dialog -> {
            String ma = Ui.chu(form.layoutMaCanHo);
            String dienTichText = Ui.chu(form.layoutDienTich);
            Integer toaNhaId = toaNha.get(String.valueOf(form.edtToaNha.getText()));
            form.layoutMaCanHo.setError(KiemTra.batBuoc(ma, getString(R.string.ma_can_ho), 20));
            form.layoutDienTich.setError(KiemTra.dienTich(dienTichText));
            if (!Ui.hopLe(form.layoutMaCanHo, form.layoutDienTich)) {
                return false;
            }
            BigDecimal dienTich = new BigDecimal(dienTichText);
            String maMoi = ma.equals(canHo.maCanHo) ? null : ma;
            BigDecimal dienTichMoi = dienTich.compareTo(canHo.dienTich) == 0 ? null : dienTich;
            Integer toaNhaMoi = toaNhaId == null || toaNhaId == canHo.toaNhaId ? null : toaNhaId;
            if (maMoi == null && dienTichMoi == null && toaNhaMoi == null) {
                return true; // nothing changed; the backend rejects an empty PATCH
            }
            luuCanHo(dialog, form, maMoi, dienTichMoi, toaNhaMoi);
            return false;
        });
    }

    private void luuCanHo(AlertDialog dialog, DialogApartmentBinding form, String ma, BigDecimal dienTich, Integer toaNhaId) {
        dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(false);
        Async.run(() -> repository.suaCanHo(canHoId, ma, dienTich, toaNhaId), new Async.Callback<CanHo>() {
            @Override
            public void onSuccess(CanHo result) {
                dialog.dismiss();
                setResult(RESULT_OK);
                Snackbar.make(binding.getRoot(), R.string.da_cap_nhat_can_ho, Snackbar.LENGTH_SHORT)
                        .setAnchorView(binding.fabThem.getVisibility() == View.VISIBLE ? binding.fabThem : null).show();
                tai();
            }

            @Override
            public void onError(Exception error) {
                if (Ui.hetPhien(ApartmentDetailActivity.this, error)) {
                    return;
                }
                dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(true);
                // 409 duplicate code, 400 unknown building: both messages name the problem.
                form.layoutMaCanHo.setError(ApiException.thongBao(error));
            }
        });
    }

    /** Required by the course: confirm before every delete-like action. */
    private void xacNhanHuyGan(CanHo.CuDan cuDan) {
        new MaterialAlertDialogBuilder(this)
                .setTitle(R.string.huy_gan)
                .setMessage(getString(R.string.huy_gan_hoi, cuDan.hoTen))
                .setNegativeButton(R.string.huy, null)
                .setPositiveButton(R.string.huy_gan, (d, w) -> huyGan(cuDan))
                .show();
    }

    private void huyGan(CanHo.CuDan cuDan) {
        dangTai(true);
        Async.run(() -> {
            repository.huyGanCuDan(canHoId, cuDan.id);
            return true;
        }, new Async.Callback<Boolean>() {
            @Override
            public void onSuccess(Boolean ok) {
                Snackbar.make(binding.getRoot(), getString(R.string.da_huy_gan, cuDan.hoTen), Snackbar.LENGTH_LONG)
                        .setAnchorView(binding.fabThem).show();
                tai();
            }

            @Override
            public void onError(Exception error) {
                dangTai(false);
                if (!Ui.hetPhien(ApartmentDetailActivity.this, error)) {
                    Snackbar.make(binding.getRoot(), ApiException.thongBao(error), Snackbar.LENGTH_LONG)
                            .setAnchorView(binding.fabThem).show();
                }
            }
        });
    }

    private void dangTai(boolean loading) {
        binding.progress.setVisibility(loading ? View.VISIBLE : View.INVISIBLE);
    }

    private void hienTrangThai(String message) {
        binding.txtTrangThai.setText(message);
        binding.txtTrangThai.setVisibility(message == null ? View.GONE : View.VISIBLE);
    }

    private final class Adapter extends RecyclerView.Adapter<Adapter.Holder> {
        private List<CanHo.CuDan> items = new ArrayList<>();

        @SuppressLint("NotifyDataSetChanged") // whole list reloaded from the server
        void setData(List<CanHo.CuDan> data) {
            items = data;
            notifyDataSetChanged();
        }

        @NonNull
        @Override
        public Holder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
            return new Holder(ItemResidentBinding.inflate(LayoutInflater.from(parent.getContext()), parent, false));
        }

        @Override
        public void onBindViewHolder(@NonNull Holder holder, int position) {
            CanHo.CuDan cuDan = items.get(position);
            holder.b.txtHoTen.setText(cuDan.hoTen);
            boolean chuSoHuu = "CHU_SO_HUU".equals(cuDan.vaiTroCuDan);
            Ui.nhan(holder.b.txtVaiTro, getString(chuSoHuu ? R.string.chu_so_huu : R.string.nguoi_thue),
                    chuSoHuu ? R.color.status_ok_bg : R.color.status_muted_bg,
                    chuSoHuu ? R.color.status_ok_fg : R.color.status_muted_fg);
            holder.b.txtLienHe.setText(Ui.cham(cuDan.email, cuDan.sdt));
            holder.b.txtThoiHan.setText(cuDan.ketThuc == null ? getString(R.string.tu_ngay, Ui.ngayTuServer(cuDan.batDau))
                    : getString(R.string.tu_ngay_den, Ui.ngayTuServer(cuDan.batDau), Ui.ngayTuServer(cuDan.ketThuc)));
            // Backend keeps a resident active through their end date, and DELETE only ends open-ended
            // stays, so the button is offered only when there is no end date yet.
            holder.b.btnHuyGan.setVisibility(cuDan.ketThuc == null ? View.VISIBLE : View.GONE);
            holder.b.btnHuyGan.setOnClickListener(v -> xacNhanHuyGan(cuDan));
        }

        @Override
        public int getItemCount() {
            return items.size();
        }

        final class Holder extends RecyclerView.ViewHolder {
            final ItemResidentBinding b;

            Holder(ItemResidentBinding b) {
                super(b.getRoot());
                this.b = b;
            }
        }
    }
}
