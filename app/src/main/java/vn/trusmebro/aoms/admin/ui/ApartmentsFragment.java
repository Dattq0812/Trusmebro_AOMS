package vn.trusmebro.aoms.admin.ui;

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

import java.util.HashSet;
import java.util.List;
import java.util.Set;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.data.ApartmentRepository;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.databinding.FragmentApartmentsBinding;
import vn.trusmebro.aoms.admin.model.CanHo;

public class ApartmentsFragment extends Fragment {
    private FragmentApartmentsBinding binding;
    private ApartmentRepository repository;
    /** Detail returns RESULT_OK after the apartment was edited, so the list shows the new code/area. */
    private final ActivityResultLauncher<Intent> moChiTiet = registerForActivityResult(
            new ActivityResultContracts.StartActivityForResult(), result -> {
                if (result.getResultCode() == android.app.Activity.RESULT_OK && binding != null) {
                    taiDanhSach();
                }
            });
    private final ApartmentAdapter adapter = new ApartmentAdapter(canHo ->
            moChiTiet.launch(ApartmentDetailActivity.intent(requireContext(), canHo.id)));

    @Override
    public View onCreateView(@NonNull LayoutInflater inflater, @Nullable ViewGroup container, @Nullable Bundle state) {
        binding = FragmentApartmentsBinding.inflate(inflater, container, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle state) {
        repository = new ApartmentRepository(requireContext());
        binding.recycler.setLayoutManager(new GridLayoutManager(requireContext(), Ui.soCot(view)));
        binding.recycler.setAdapter(adapter);
        binding.swipe.setOnRefreshListener(this::taiDanhSach);
        taiDanhSach();
    }

    private void taiDanhSach() {
        binding.swipe.setRefreshing(true);
        Async.run(repository::danhSach, new Async.Callback<List<CanHo>>() {
            @Override
            public void onSuccess(List<CanHo> result) {
                if (binding == null) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                adapter.submitList(result);
                Set<Integer> toaNha = new HashSet<>();
                for (CanHo canHo : result) {
                    toaNha.add(canHo.toaNhaId);
                }
                binding.txtTongQuan.setText(getString(R.string.tong_can_ho, result.size(), toaNha.size()));
                hienTrangThai(result.isEmpty() ? getString(R.string.chua_co_can_ho) : null);
            }

            @Override
            public void onError(Exception error) {
                if (binding == null || Ui.hetPhien(requireActivity(), error)) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                // Keep any list already shown; only show the message when there is nothing to look at.
                if (adapter.getItemCount() == 0) {
                    hienTrangThai(getString(R.string.keo_thu_lai, ApiException.thongBao(error)));
                }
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
}
