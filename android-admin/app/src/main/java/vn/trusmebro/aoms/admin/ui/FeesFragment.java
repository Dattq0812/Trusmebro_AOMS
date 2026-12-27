package vn.trusmebro.aoms.admin.ui;

import android.annotation.SuppressLint;
import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;

import androidx.activity.result.ActivityResultLauncher;
import androidx.activity.result.contract.ActivityResultContracts;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.fragment.app.Fragment;
import androidx.recyclerview.widget.GridLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.snackbar.Snackbar;

import java.util.ArrayList;
import java.util.List;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.BillingRepository;
import vn.trusmebro.aoms.admin.databinding.FragmentFeesBinding;
import vn.trusmebro.aoms.admin.databinding.ItemFeeBinding;
import vn.trusmebro.aoms.admin.model.KhoanPhi;

/** Recurring fees per building (phí quản lý theo m², gửi xe, nước, quỹ bảo trì...). Tap to edit. */
public class FeesFragment extends Fragment {
    private FragmentFeesBinding binding;
    private BillingRepository billing;
    private final Adapter adapter = new Adapter();

    private final ActivityResultLauncher<Intent> moForm = registerForActivityResult(
            new ActivityResultContracts.StartActivityForResult(), result -> {
                if (result.getResultCode() == Activity.RESULT_OK && binding != null) {
                    Snackbar.make(binding.getRoot(), R.string.da_luu_khoan_phi, Snackbar.LENGTH_SHORT)
                            .setAnchorView(binding.fabThem).show();
                    taiDanhSach();
                }
            });

    @Override
    public View onCreateView(@NonNull LayoutInflater inflater, @Nullable ViewGroup container, @Nullable Bundle state) {
        binding = FragmentFeesBinding.inflate(inflater, container, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle state) {
        billing = new BillingRepository(requireContext());
        binding.recycler.setLayoutManager(new GridLayoutManager(requireContext(), Ui.soCot(view)));
        binding.recycler.setAdapter(adapter);
        binding.swipe.setOnRefreshListener(this::taiDanhSach);
        binding.fabThem.setOnClickListener(v -> moForm.launch(new Intent(requireContext(), FeeFormActivity.class)));
        taiDanhSach();
    }

    private void taiDanhSach() {
        binding.swipe.setRefreshing(true);
        Async.run(billing::khoanPhi, new Async.Callback<List<KhoanPhi>>() {
            @Override
            public void onSuccess(List<KhoanPhi> result) {
                if (binding == null) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                adapter.setData(result);
                hienTrangThai(result.isEmpty() ? getString(R.string.chua_co_khoan_phi) : null);
            }

            @Override
            public void onError(Exception error) {
                if (binding == null || Ui.hetPhien(requireActivity(), error)) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                if (adapter.getItemCount() == 0) {
                    hienTrangThai(getString(R.string.keo_thu_lai, ApiException.thongBao(error)));
                } else {
                    Snackbar.make(binding.getRoot(), ApiException.thongBao(error), Snackbar.LENGTH_LONG).show();
                }
            }
        });
    }

    private void hienTrangThai(String message) {
        binding.txtTrangThai.setText(message);
        binding.txtTrangThai.setVisibility(message == null ? View.GONE : View.VISIBLE);
    }

    private void sua(KhoanPhi phi) {
        moForm.launch(FeeFormActivity.suaIntent(requireContext(), phi));
    }

    @Override
    public void onDestroyView() {
        super.onDestroyView();
        binding = null;
    }

    private final class Adapter extends RecyclerView.Adapter<Adapter.Holder> {
        private List<KhoanPhi> items = new ArrayList<>();

        @SuppressLint("NotifyDataSetChanged") // whole list reloaded from the server
        void setData(List<KhoanPhi> data) {
            items = data;
            notifyDataSetChanged();
        }

        @NonNull
        @Override
        public Holder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
            return new Holder(ItemFeeBinding.inflate(LayoutInflater.from(parent.getContext()), parent, false));
        }

        @Override
        public void onBindViewHolder(@NonNull Holder holder, int position) {
            KhoanPhi phi = items.get(position);
            holder.b.txtTen.setText(phi.ten);
            holder.b.txtMoTa.setText(Ui.cham(phi.tenToaNha, KhoanPhi.nhanCachTinh(phi.cachTinh), KhoanPhi.nhanChuKy(phi.chuKy)));
            holder.b.txtDonGia.setText(Ui.tien(phi.donGia).concat(phi.donVi()));
            holder.b.getRoot().setOnClickListener(v -> sua(phi));
            holder.b.btnSoLuong.setVisibility(KhoanPhi.THEO_SO_LUONG.equals(phi.cachTinh) ? View.VISIBLE : View.GONE);
            holder.b.btnSoLuong.setOnClickListener(v -> startActivity(FeeQuantityActivity.intent(requireContext(), phi)));
        }

        @Override
        public int getItemCount() {
            return items.size();
        }

        final class Holder extends RecyclerView.ViewHolder {
            final ItemFeeBinding b;

            Holder(ItemFeeBinding b) {
                super(b.getRoot());
                this.b = b;
            }
        }
    }
}
