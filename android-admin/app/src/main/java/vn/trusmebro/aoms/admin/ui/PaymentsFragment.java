package vn.trusmebro.aoms.admin.ui;

import android.annotation.SuppressLint;
import android.content.Context;
import android.graphics.Bitmap;
import android.os.Bundle;
import android.text.TextUtils;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.fragment.app.Fragment;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.dialog.MaterialAlertDialogBuilder;
import com.google.android.material.snackbar.Snackbar;
import com.google.android.material.tabs.TabLayout;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.Collection;
import java.util.Collections;
import java.util.List;
import java.util.Map;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.billing.CongNo;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.BillingRepository;
import vn.trusmebro.aoms.admin.data.ImageRepository;
import vn.trusmebro.aoms.admin.data.ServiceRepository;
import vn.trusmebro.aoms.admin.databinding.FragmentPaymentsBinding;
import vn.trusmebro.aoms.admin.databinding.ItemDebtBinding;
import vn.trusmebro.aoms.admin.databinding.ItemPaymentBinding;
import vn.trusmebro.aoms.admin.model.HoaDon;
import vn.trusmebro.aoms.admin.model.ThanhToan;
import vn.trusmebro.aoms.admin.model.ThongBao;

/**
 * Fee collection: tab 1 approves/rejects residents' payment claims, tab 2 lists apartments that still
 * owe, most months first, flagging those owing more than 2 months, each with a "Nhắc nợ" button,
 * tab 3 lists the money already collected, filtered by the day it came in.
 */
public class PaymentsFragment extends Fragment {
    private FragmentPaymentsBinding binding;
    private BillingRepository billing;
    private final PaymentAdapter paymentAdapter = new PaymentAdapter();
    private final DebtAdapter debtAdapter = new DebtAdapter();
    private final LocNgay locNgay = new LocNgay();
    /** Everything loaded for tab 3; the date chip filters it on the phone. */
    private DanhSach daThu;
    private final CardAdapter<ThanhToan> daThuAdapter = new CardAdapter<>((b, tt) -> {
        b.txtTieuDe.setText(tenHoaDon(tt, daThu.hoaDon.get(tt.hoaDonId)));
        b.txtChiTiet.setText(tt.thanhToanGiaLap
                ? Ui.dong(Ui.tien(tt.soTien), getString(R.string.giao_dich_gia_lap)) : Ui.tien(tt.soTien));
        b.txtPhu.setText(getString(R.string.thu_luc, Ui.thoiGianTuServer(lucThu(tt)), tt.maGiaoDich));
        b.getRoot().setOnClickListener(v -> startActivity(InvoiceDetailActivity.intent(requireContext(), tt.hoaDonId)));
    });
    private int tab;

    static PaymentsFragment moTab(int tab) {
        Bundle args = new Bundle();
        args.putInt("tab", tab);
        PaymentsFragment fragment = new PaymentsFragment();
        fragment.setArguments(args);
        return fragment;
    }

    private static final class DanhSach {
        final List<ThanhToan> thanhToan;
        final Map<Integer, HoaDon> hoaDon;

        DanhSach(List<ThanhToan> thanhToan, Map<Integer, HoaDon> hoaDon) {
            this.thanhToan = thanhToan;
            this.hoaDon = hoaDon;
        }
    }

    @Override
    public View onCreateView(@NonNull LayoutInflater inflater, @Nullable ViewGroup container, @Nullable Bundle state) {
        binding = FragmentPaymentsBinding.inflate(inflater, container, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle state) {
        billing = new BillingRepository(requireContext());
        Ui.luoi(binding.recycler);
        Bundle nguon = state != null ? state : getArguments();
        tab = nguon == null ? 0 : nguon.getInt("tab");
        TabLayout.Tab selected = binding.tabs.getTabAt(tab);
        if (selected != null) {
            selected.select();
        }
        binding.tabs.addOnTabSelectedListener(new TabLayout.OnTabSelectedListener() {
            @Override
            public void onTabSelected(TabLayout.Tab t) {
                tab = t.getPosition();
                taiDuLieu();
            }

            @Override
            public void onTabUnselected(TabLayout.Tab t) {
            }

            @Override
            public void onTabReselected(TabLayout.Tab t) {
            }
        });
        Ui.iconTrong(binding.txtTrangThai, R.drawable.ic_payments);
        binding.swipe.setOnRefreshListener(this::taiDuLieu);
        locNgay.gan(binding.chipNgay, getChildFragmentManager(), state, this::hienDaThu);
        taiDuLieu();
    }

    @Override
    public void onSaveInstanceState(@NonNull Bundle outState) {
        super.onSaveInstanceState(outState);
        outState.putInt("tab", tab);
        locNgay.luu(outState);
    }

    private void taiDuLieu() {
        binding.swipe.setRefreshing(true);
        hienTrangThai(null);
        binding.chipNgay.setVisibility(tab == 2 ? View.VISIBLE : View.GONE);
        if (tab == 0) {
            binding.recycler.setAdapter(paymentAdapter);
            Async.run(() -> new DanhSach(billing.thanhToanChoDuyet(), billing.tatCaHoaDon()),
                    new Callback<DanhSach>(0) {
                        @Override
                        void hien(DanhSach result) {
                            paymentAdapter.setData(result.thanhToan, result.hoaDon);
                            binding.txtTomTat.setText(getString(R.string.so_giao_dich_cho, result.thanhToan.size()));
                            hienTrangThai(result.thanhToan.isEmpty() ? getString(R.string.khong_co_thanh_toan) : null);
                        }
                    });
        } else if (tab == 2) {
            binding.recycler.setAdapter(daThuAdapter);
            Async.run(() -> new DanhSach(billing.thanhToanDaThu(), billing.tatCaHoaDon()), new Callback<DanhSach>(2) {
                @Override
                void hien(DanhSach result) {
                    daThu = result;
                    hienDaThu();
                }
            });
        } else {
            binding.recycler.setAdapter(debtAdapter);
            Async.run(() -> CongNo.theoCanHo(billing.congNo()), new Callback<List<CongNo.CanHoNo>>(1) {
                @Override
                void hien(List<CongNo.CanHoNo> rows) {
                    debtAdapter.setData(rows);
                    BigDecimal tong = BigDecimal.ZERO;
                    int trenNguong = 0;
                    for (CongNo.CanHoNo row : rows) {
                        tong = tong.add(row.tong);
                        trenNguong += row.noTrenNguong() ? 1 : 0;
                    }
                    binding.txtTomTat.setText(getString(R.string.tom_tat_cong_no, rows.size(), trenNguong, CongNo.NGUONG_THANG, Ui.tien(tong)));
                    hienTrangThai(rows.isEmpty() ? getString(R.string.khong_co_cong_no) : null);
                }
            });
        }
    }

    private void hienDaThu() {
        if (binding == null || daThu == null || tab != 2) {
            return;
        }
        List<ThanhToan> rows = new ArrayList<>();
        BigDecimal tong = BigDecimal.ZERO;
        int giaLap = 0;
        for (ThanhToan tt : daThu.thanhToan) {
            if (locNgay.khop(lucThu(tt))) {
                rows.add(tt);
                if (tt.thanhToanGiaLap) {
                    giaLap++;
                } else {
                    tong = tong.add(tt.soTien);
                }
            }
        }
        daThuAdapter.setData(rows);
        binding.txtTomTat.setText(Ui.dong(
                getString(R.string.so_khoan_da_thu, rows.size() - giaLap, Ui.tien(tong)),
                giaLap > 0 ? getString(R.string.so_gia_lap, giaLap) : null));
        hienTrangThai(rows.isEmpty() ? getString(R.string.chua_thu_khoan_nao) : null);
    }

    private static String lucThu(ThanhToan tt) {
        return tt.duyetLuc == null ? tt.taoLuc : tt.duyetLuc;
    }

    private String tenHoaDon(ThanhToan tt, HoaDon hd) {
        return hd == null ? getString(R.string.hoa_don_so, tt.hoaDonId)
                : getString(R.string.hoa_don_tieu_de, hd.maCanHo, Ui.thang(hd.thang));
    }

    /** Shared success/error handling; ignores results for a tab the user already left. */
    private abstract class Callback<T> implements Async.Callback<T> {
        private final int forTab;

        Callback(int forTab) {
            this.forTab = forTab;
        }

        abstract void hien(T result);

        @Override
        public void onSuccess(T result) {
            if (binding == null || tab != forTab) {
                return;
            }
            binding.swipe.setRefreshing(false);
            hien(result);
        }

        @Override
        public void onError(Exception error) {
            if (binding == null || Ui.hetPhien(requireActivity(), error) || tab != forTab) {
                return;
            }
            binding.swipe.setRefreshing(false);
            binding.txtTomTat.setText("");
            hienTrangThai(getString(R.string.keo_thu_lai, ApiException.thongBao(error)));
        }
    }

    private void xemAnh(ThanhToan tt, String moTa) {
        binding.swipe.setRefreshing(true);
        Async.run(() -> ImageRepository.tai(requireContext(), tt.anhBienLai), new Async.Callback<Bitmap>() {
            @Override
            public void onSuccess(Bitmap anh) {
                if (binding == null) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                ImageDialog.mo(requireContext(), anh, getString(R.string.anh_bien_lai_cua, moTa));
            }

            @Override
            public void onError(Exception error) {
                if (binding == null || Ui.hetPhien(requireActivity(), error)) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                Snackbar.make(binding.getRoot(), ApiException.thongBao(error), Snackbar.LENGTH_LONG).show();
            }
        });
    }

    private void xacNhan(ThanhToan tt, String moTa, boolean duyet) {
        new MaterialAlertDialogBuilder(requireContext())
                .setTitle(duyet ? R.string.duyet_thanh_toan_hoi : R.string.tu_choi_thanh_toan_hoi)
                .setMessage(getString(R.string.xac_nhan_thanh_toan, moTa, Ui.tien(tt.soTien), tt.maGiaoDich,
                        getString(duyet ? R.string.duyet_thanh_toan_mo_ta : R.string.tu_choi_thanh_toan_mo_ta)))
                .setNegativeButton(R.string.huy, null)
                .setPositiveButton(duyet ? R.string.duyet : R.string.tu_choi, (d, w) -> xuLy(tt, duyet))
                .show();
    }

    private void xuLy(ThanhToan tt, boolean duyet) {
        binding.swipe.setRefreshing(true);
        Async.run(() -> {
            if (duyet) {
                billing.duyet(tt.id);
            } else {
                billing.tuChoi(tt.id);
            }
            return true;
        }, new Async.Callback<Boolean>() {
            @Override
            public void onSuccess(Boolean ok) {
                if (binding == null) {
                    return;
                }
                Snackbar.make(binding.getRoot(), duyet ? R.string.da_duyet_thanh_toan : R.string.da_tu_choi_giao_dich,
                        Snackbar.LENGTH_LONG).show();
                taiDuLieu();
            }

            @Override
            public void onError(Exception error) {
                if (binding == null || Ui.hetPhien(requireActivity(), error)) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                Snackbar.make(binding.getRoot(), ApiException.thongBao(error), Snackbar.LENGTH_LONG).show();
                taiDuLieu();
            }
        });
    }

    private String phuongThuc(String ma) {
        return "TIEN_MAT".equals(ma) ? getString(R.string.tien_mat)
                : "CHUYEN_KHOAN".equals(ma) ? getString(R.string.chuyen_khoan) : ma;
    }

    private void hienTrangThai(String message) {
        binding.txtTrangThai.setText(message);
        binding.txtTrangThai.setVisibility(message == null ? View.GONE : View.VISIBLE);
    }

    @Override
    public void onDestroyView() {
        super.onDestroyView();
        binding = null;
    }

    private final class PaymentAdapter extends RecyclerView.Adapter<PaymentAdapter.Holder> {
        private List<ThanhToan> items = new ArrayList<>();
        private Map<Integer, HoaDon> hoaDon = Collections.emptyMap();

        @SuppressLint("NotifyDataSetChanged") // whole list reloaded from the server
        void setData(List<ThanhToan> data, Map<Integer, HoaDon> hoaDon) {
            this.items = data;
            this.hoaDon = hoaDon;
            notifyDataSetChanged();
        }

        @NonNull
        @Override
        public Holder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
            return new Holder(ItemPaymentBinding.inflate(LayoutInflater.from(parent.getContext()), parent, false));
        }

        @Override
        public void onBindViewHolder(@NonNull Holder holder, int position) {
            ThanhToan tt = items.get(position);
            String moTa = tenHoaDon(tt, hoaDon.get(tt.hoaDonId));
            holder.b.txtTieuDe.setText(moTa);
            holder.b.txtChiTiet.setText(Ui.dong(getString(R.string.thanh_toan_chi_tiet, phuongThuc(tt.phuongThuc), tt.maGiaoDich, Ui.ngayTuServer(tt.taoLuc)),
                    tt.thanhToanGiaLap ? getString(R.string.giao_dich_gia_lap) : null,
                    tt.ghiChu == null || tt.ghiChu.isEmpty() ? null : getString(R.string.ghi_chu_x, tt.ghiChu),
                    "CHUYEN_KHOAN".equals(tt.phuongThuc) && tt.anhBienLai == null ? getString(R.string.chua_co_anh_bien_lai) : null));
            holder.b.btnAnh.setVisibility(tt.anhBienLai == null ? View.GONE : View.VISIBLE);
            holder.b.btnAnh.setOnClickListener(v -> xemAnh(tt, moTa));
            holder.b.txtSoTien.setText(Ui.tien(tt.soTien));
            holder.b.btnDuyet.setOnClickListener(v -> xacNhan(tt, moTa, true));
            holder.b.btnDuyet.setVisibility(tt.thanhToanGiaLap ? View.GONE : View.VISIBLE);
            holder.b.btnTuChoi.setOnClickListener(v -> xacNhan(tt, moTa, false));
        }

        @Override
        public int getItemCount() {
            return items.size();
        }

        final class Holder extends RecyclerView.ViewHolder {
            final ItemPaymentBinding b;

            Holder(ItemPaymentBinding b) {
                super(b.getRoot());
                this.b = b;
            }
        }
    }

    /** "2026-11", "2026-12" → "11/2026, 12/2026". TextUtils.join: String.join needs API 26, minSdk is 24. */
    static String danhSachThang(Collection<String> yyyyMm) {
        List<String> thang = new ArrayList<>();
        for (String t : yyyyMm) {
            thang.add(Ui.thang(t));
        }
        return TextUtils.join(", ", thang);
    }

    /** Preview the reminder, then send it as a CAN_HO notification to that apartment's current residents. */
    private void nhacNo(CongNo.CanHoNo row) {
        String tieuDe = getString(R.string.nhac_no_tieu_de);
        String noiDung = getString(R.string.nhac_no_noi_dung, row.maCanHo, row.thang.size(),
                danhSachThang(row.thang), Ui.tien(row.tong));
        new MaterialAlertDialogBuilder(requireContext())
                .setTitle(getString(R.string.nhac_no_hoi, row.maCanHo))
                .setMessage(noiDung)
                .setNegativeButton(R.string.huy, null)
                .setPositiveButton(R.string.gui, (d, w) -> guiNhacNo(row, tieuDe, noiDung))
                .show();
    }

    private void guiNhacNo(CongNo.CanHoNo row, String tieuDe, String noiDung) {
        binding.swipe.setRefreshing(true);
        Async.run(() -> new ServiceRepository(requireContext())
                        .guiThongBao(tieuDe, noiDung, ThongBao.CAN_HO, null, row.canHoId),
                new Async.Callback<Integer>() {
                    @Override
                    public void onSuccess(Integer soNguoiNhan) {
                        if (binding == null) {
                            return;
                        }
                        binding.swipe.setRefreshing(false);
                        Snackbar.make(binding.getRoot(), soNguoiNhan == 0
                                ? getString(R.string.can_chua_co_cu_dan, row.maCanHo)
                                : getString(R.string.da_gui_nhac_no, row.maCanHo, soNguoiNhan), Snackbar.LENGTH_LONG).show();
                    }

                    @Override
                    public void onError(Exception error) {
                        if (binding == null || Ui.hetPhien(requireActivity(), error)) {
                            return;
                        }
                        binding.swipe.setRefreshing(false);
                        Snackbar.make(binding.getRoot(), ApiException.thongBao(error), Snackbar.LENGTH_LONG).show();
                    }
                });
    }

    private final class DebtAdapter extends RecyclerView.Adapter<DebtAdapter.Holder> {
        private List<CongNo.CanHoNo> items = new ArrayList<>();

        @SuppressLint("NotifyDataSetChanged") // whole list reloaded from the server
        void setData(List<CongNo.CanHoNo> data) {
            items = data;
            notifyDataSetChanged();
        }

        @NonNull
        @Override
        public Holder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
            return new Holder(ItemDebtBinding.inflate(LayoutInflater.from(parent.getContext()), parent, false));
        }

        @Override
        public void onBindViewHolder(@NonNull Holder holder, int position) {
            CongNo.CanHoNo row = items.get(position);
            Context c = holder.itemView.getContext();
            holder.b.txtCanHo.setText(Ui.cham(row.maCanHo, row.tenToaNha));
            holder.b.txtThang.setText(c.getString(R.string.thang_chua_dong, row.thang.size(), danhSachThang(row.thang)));
            holder.b.txtTong.setText(Ui.tien(row.tong));
            if (row.noTrenNguong()) {
                Ui.nhan(holder.b.txtNhan, c.getString(R.string.no_tren_nguong, CongNo.NGUONG_THANG), R.color.status_bad_bg, R.color.status_bad_fg);
            } else if (row.quaHan) {
                Ui.nhan(holder.b.txtNhan, c.getString(R.string.qua_han), R.color.status_warn_bg, R.color.status_warn_fg);
            } else {
                Ui.nhan(holder.b.txtNhan, c.getString(R.string.trong_han), R.color.status_muted_bg, R.color.status_muted_fg);
            }
            holder.b.btnNhacNo.setOnClickListener(v -> nhacNo(row));
        }

        @Override
        public int getItemCount() {
            return items.size();
        }

        final class Holder extends RecyclerView.ViewHolder {
            final ItemDebtBinding b;

            Holder(ItemDebtBinding b) {
                super(b.getRoot());
                this.b = b;
            }
        }
    }
}
