package vn.trusmebro.aoms.admin.ui;

import android.content.Intent;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextWatcher;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;

import androidx.activity.result.ActivityResultLauncher;
import androidx.activity.result.contract.ActivityResultContracts;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.fragment.app.Fragment;

import com.google.android.material.chip.Chip;
import com.google.android.material.snackbar.Snackbar;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.data.ApartmentRepository;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.databinding.FragmentApartmentsBinding;
import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.ToaNha;

/** Apartment list with who lives where, a search box, one filter chip per building and "Căn trống" (filtered on the phone). */
public class ApartmentsFragment extends Fragment {
    private FragmentApartmentsBinding binding;
    private ApartmentRepository repository;
    private List<CanHo> tatCa = new ArrayList<>();
    /** Building id of the selected chip; 0 = all buildings. */
    private int toaNhaLoc;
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
        toaNhaLoc = state == null ? 0 : state.getInt("toaNha");
        Ui.luoi(binding.recycler);
        binding.recycler.setAdapter(adapter);
        Ui.iconTrong(binding.txtTrangThai, R.drawable.ic_apartment);
        binding.swipe.setOnRefreshListener(this::taiDanhSach);
        binding.edtTim.addTextChangedListener(new TextWatcher() {
            @Override
            public void beforeTextChanged(CharSequence s, int start, int count, int after) {
            }

            @Override
            public void onTextChanged(CharSequence s, int start, int before, int count) {
            }

            @Override
            public void afterTextChanged(Editable s) {
                apLoc();
            }
        });
        binding.chipLoc.setOnCheckedStateChangeListener((group, ids) -> {
            if (!ids.isEmpty()) {
                toaNhaLoc = (int) group.findViewById(ids.get(0)).getTag();
                apLoc();
            }
        });
        binding.chipTrong.setOnCheckedChangeListener((chip, checked) -> apLoc());
        binding.fab.setOnClickListener(v -> themCanHo());
        taiDanhSach();
    }

    /** Loads the buildings first: a new building without apartments is not in the list on screen. */
    private void themCanHo() {
        binding.swipe.setRefreshing(true);
        Async.run(repository::toaNha, new Async.Callback<List<ToaNha>>() {
            @Override
            public void onSuccess(List<ToaNha> toaNha) {
                if (binding == null) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                if (toaNha.isEmpty()) {
                    thongBao(getString(R.string.can_toa_nha_truoc));
                    return;
                }
                String chon = toaNha.size() == 1 ? toaNha.get(0).ten : null;
                for (ToaNha item : toaNha) {
                    chon = item.id == toaNhaLoc ? item.ten : chon;
                }
                ApartmentDialog.mo(requireActivity(), ToaNha.theoTen(toaNha), null, chon, canHo -> {
                    if (binding != null) {
                        thongBao(getString(R.string.da_luu_x, canHo.maCanHo));
                        taiDanhSach();
                    }
                });
            }

            @Override
            public void onError(Exception error) {
                if (binding == null || Ui.hetPhien(requireActivity(), error)) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                thongBao(ApiException.thongBao(error));
            }
        });
    }

    private void thongBao(String message) {
        Snackbar.make(binding.getRoot(), message, Snackbar.LENGTH_LONG).setAnchorView(binding.fab).show();
    }

    @Override
    public void onSaveInstanceState(@NonNull Bundle outState) {
        super.onSaveInstanceState(outState);
        outState.putInt("toaNha", toaNhaLoc);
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
                tatCa = result;
                dungChipToaNha();
                apLoc();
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

    /** One chip per building in list order; a building that disappeared falls back to "Tất cả". */
    private void dungChipToaNha() {
        Map<Integer, String> toaNha = new LinkedHashMap<>();
        for (CanHo canHo : tatCa) {
            toaNha.put(canHo.toaNhaId, canHo.tenToaNha);
        }
        if (!toaNha.containsKey(toaNhaLoc)) {
            toaNhaLoc = 0;
        }
        binding.chipLoc.removeAllViews();
        themChip(0, getString(R.string.tat_ca));
        for (Map.Entry<Integer, String> e : toaNha.entrySet()) {
            themChip(e.getKey(), e.getValue());
        }
        binding.chipLoc.setVisibility(toaNha.size() > 1 ? View.VISIBLE : View.GONE);
        binding.khungLoc.setVisibility(tatCa.isEmpty() ? View.GONE : View.VISIBLE);
    }

    private void themChip(int toaNhaId, String text) {
        Chip chip = (Chip) getLayoutInflater().inflate(R.layout.chip_loc, binding.chipLoc, false);
        chip.setId(View.generateViewId());
        chip.setTag(toaNhaId);
        chip.setText(text);
        chip.setChecked(toaNhaId == toaNhaLoc);
        binding.chipLoc.addView(chip);
    }

    private void apLoc() {
        if (binding == null) {
            return;
        }
        String tuKhoa = String.valueOf(binding.edtTim.getText());
        List<CanHo> loc = new ArrayList<>();
        for (CanHo canHo : tatCa) {
            if ((toaNhaLoc == 0 || canHo.toaNhaId == toaNhaLoc) && canHo.khop(tuKhoa)) {
                loc.add(canHo);
            }
        }
        binding.chipTrong.setText(getString(R.string.tab_dem, getString(R.string.can_trong), CanHo.soTrong(loc)));
        if (binding.chipTrong.isChecked()) {
            loc.removeIf(canHo -> !canHo.trong());
        }
        adapter.submitList(loc);
        if (loc.size() == tatCa.size()) {
            int soToaNha = (int) tatCa.stream().mapToInt(c -> c.toaNhaId).distinct().count();
            binding.txtTongQuan.setText(getString(R.string.tong_can_ho, tatCa.size(), soToaNha,
                    CanHo.phanTramLapDay(CanHo.soTrong(tatCa), tatCa.size())));
        } else {
            binding.txtTongQuan.setText(getString(R.string.tong_can_ho_loc, loc.size(), tatCa.size()));
        }
        hienTrangThai(tatCa.isEmpty() ? getString(R.string.chua_co_can_ho)
                : loc.isEmpty() ? getString(R.string.khong_co_can_ho_phu_hop) : null);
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
