package vn.trusmebro.aoms.admin.ui;

import android.annotation.SuppressLint;
import android.os.Bundle;
import android.text.TextUtils;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.fragment.app.Fragment;
import androidx.recyclerview.widget.GridLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.dialog.MaterialAlertDialogBuilder;
import com.google.android.material.snackbar.Snackbar;
import com.google.android.material.tabs.TabLayout;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Map;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.billing.CongNo;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.BillingRepository;
import vn.trusmebro.aoms.admin.databinding.FragmentPaymentsBinding;
import vn.trusmebro.aoms.admin.databinding.ItemDebtBinding;
import vn.trusmebro.aoms.admin.databinding.ItemPaymentBinding;
import vn.trusmebro.aoms.admin.model.HoaDon;
import vn.trusmebro.aoms.admin.model.ThanhToan;

/**
 * Fee collection: tab 1 approves/rejects residents' payment claims, tab 2 lists apartments that still
 * owe, most months first, flagging those owing more than 2 months.
 */
public class PaymentsFragment extends Fragment {
    private FragmentPaymentsBinding binding;
    private BillingRepository billing;
    private final PaymentAdapter paymentAdapter = new PaymentAdapter();
    private final DebtAdapter debtAdapter = new DebtAdapter();
    private int tab;

    private static final class ChoDuyet {
        final List<ThanhToan> thanhToan;
        final Map<Integer, HoaDon> hoaDon;

        ChoDuyet(List<ThanhToan> thanhToan, Map<Integer, HoaDon> hoaDon) {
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
        binding.recycler.setLayoutManager(new GridLayoutManager(requireContext(), Ui.soCot(view)));
        tab = state == null ? 0 : state.getInt("tab");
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
        binding.swipe.setOnRefreshListener(this::taiDuLieu);
        taiDuLieu();
    }

    @Override
    public void onSaveInstanceState(@NonNull Bundle outState) {
        super.onSaveInstanceState(outState);
        outState.putInt("tab", tab);
    }

    private void taiDuLieu() {
        binding.swipe.setRefreshing(true);
        hienTrangThai(null);
        if (tab == 0) {
            binding.recycler.setAdapter(paymentAdapter);
            Async.run(() -> new ChoDuyet(billing.thanhToanChoDuyet(), billing.tatCaHoaDon()),
                    new Callback<ChoDuyet>(0) {
                        @Override
                        void hien(ChoDuyet result) {
                            paymentAdapter.setData(result.thanhToan, result.hoaDon);
                            binding.txtTomTat.setText(result.thanhToan.size() + " giao dịch chờ duyệt");
                            hienTrangThai(result.thanhToan.isEmpty() ? getString(R.string.khong_co_thanh_toan) : null);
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
                    binding.txtTomTat.setText(rows.size() + " căn đang nợ · " + trenNguong
                            + " căn nợ trên " + CongNo.NGUONG_THANG + " tháng · Tổng " + Ui.tien(tong));
                    hienTrangThai(rows.isEmpty() ? getString(R.string.khong_co_cong_no) : null);
                }
            });
        }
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
            if (binding == null || ((MainActivity) requireActivity()).hetPhien(error) || tab != forTab) {
                return;
            }
            binding.swipe.setRefreshing(false);
            binding.txtTomTat.setText("");
            hienTrangThai(ApiException.thongBao(error) + "\nKéo xuống để thử lại");
        }
    }

    private void xacNhan(ThanhToan tt, String moTa, boolean duyet) {
        new MaterialAlertDialogBuilder(requireContext())
                .setTitle(duyet ? "Duyệt thanh toán?" : "Từ chối thanh toán?")
                .setMessage(moTa + "\nSố tiền " + Ui.tien(tt.soTien) + ", mã giao dịch " + tt.maGiaoDich + ".\n"
                        + (duyet ? "Hóa đơn sẽ chuyển sang đã thanh toán và hệ thống phát hành biên lai."
                        : "Hóa đơn trở lại trạng thái chưa thanh toán."))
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
                Snackbar.make(binding.getRoot(), duyet ? "Đã duyệt, biên lai đã được phát hành" : "Đã từ chối giao dịch",
                        Snackbar.LENGTH_LONG).show();
                taiDuLieu();
            }

            @Override
            public void onError(Exception error) {
                if (binding == null || ((MainActivity) requireActivity()).hetPhien(error)) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                Snackbar.make(binding.getRoot(), ApiException.thongBao(error), Snackbar.LENGTH_LONG).show();
                taiDuLieu();
            }
        });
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
            HoaDon hd = hoaDon.get(tt.hoaDonId);
            String moTa = hd == null ? "Hóa đơn #" + tt.hoaDonId : hd.maCanHo + " · tháng " + hd.thang;
            holder.b.txtTieuDe.setText(moTa);
            holder.b.txtChiTiet.setText(tt.phuongThuc + " · Mã GD " + tt.maGiaoDich
                    + "\nGửi ngày " + Ui.ngayTuServer(tt.taoLuc)
                    + (tt.ghiChu == null || tt.ghiChu.isEmpty() ? "" : "\nGhi chú: " + tt.ghiChu));
            holder.b.txtSoTien.setText(Ui.tien(tt.soTien));
            holder.b.btnDuyet.setOnClickListener(v -> xacNhan(tt, moTa, true));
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

    private static final class DebtAdapter extends RecyclerView.Adapter<DebtAdapter.Holder> {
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
            holder.b.txtCanHo.setText(row.maCanHo + " · " + row.tenToaNha);
            // TextUtils.join: String.join needs API 26, minSdk is 24.
            holder.b.txtThang.setText(row.thang.size() + " tháng chưa đóng: " + TextUtils.join(", ", row.thang));
            holder.b.txtTong.setText(Ui.tien(row.tong));
            if (row.noTrenNguong()) {
                Ui.nhan(holder.b.txtNhan, "Nợ trên " + CongNo.NGUONG_THANG + " tháng", R.color.status_bad_bg, R.color.status_bad_fg);
            } else if (row.quaHan) {
                Ui.nhan(holder.b.txtNhan, "Quá hạn", R.color.status_warn_bg, R.color.status_warn_fg);
            } else {
                Ui.nhan(holder.b.txtNhan, "Trong hạn", R.color.status_muted_bg, R.color.status_muted_fg);
            }
        }

        @Override
        public int getItemCount() {
            return items.size();
        }

        static final class Holder extends RecyclerView.ViewHolder {
            final ItemDebtBinding b;

            Holder(ItemDebtBinding b) {
                super(b.getRoot());
                this.b = b;
            }
        }
    }
}
