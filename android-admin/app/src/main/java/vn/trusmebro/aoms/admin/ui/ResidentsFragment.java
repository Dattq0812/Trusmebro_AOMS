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
import androidx.recyclerview.widget.GridLayoutManager;

import com.google.android.material.chip.Chip;

import java.util.ArrayList;
import java.util.List;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.billing.CongNo;
import vn.trusmebro.aoms.admin.billing.NguoiO;
import vn.trusmebro.aoms.admin.data.ApartmentRepository;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.BillingRepository;
import vn.trusmebro.aoms.admin.databinding.FragmentApartmentsBinding;
import vn.trusmebro.aoms.admin.databinding.ItemCardBinding;

/** Everyone living in the complex, which apartments they are in and how many months they owe. */
public class ResidentsFragment extends Fragment {
    private static final int DANG_NO = 1;
    private static final int NO_LAU = 2;

    private FragmentApartmentsBinding binding; // same layout as the apartment list: search, chips, summary, list
    private List<NguoiO> tatCa = new ArrayList<>();
    /** 0 = everyone, DANG_NO or NO_LAU. */
    private int loc;
    /** Invoices may have been changed from the detail screen, so reload when coming back. */
    private final ActivityResultLauncher<Intent> moChiTiet = registerForActivityResult(
            new ActivityResultContracts.StartActivityForResult(), result -> {
                if (binding != null) {
                    taiDuLieu();
                }
            });
    private final CardAdapter<NguoiO> adapter = new CardAdapter<>(this::hienNguoi);

    @Override
    public View onCreateView(@NonNull LayoutInflater inflater, @Nullable ViewGroup container, @Nullable Bundle state) {
        binding = FragmentApartmentsBinding.inflate(inflater, container, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle state) {
        loc = state == null ? 0 : state.getInt("loc");
        binding.layoutTim.setHint(getString(R.string.tim_nguoi_o));
        binding.recycler.setLayoutManager(new GridLayoutManager(requireContext(), Ui.soCot(view)));
        binding.recycler.setAdapter(adapter);
        binding.swipe.setOnRefreshListener(this::taiDuLieu);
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
        themChip(0, getString(R.string.tat_ca));
        themChip(DANG_NO, getString(R.string.dang_no));
        themChip(NO_LAU, getString(R.string.no_tren_nguong, CongNo.NGUONG_THANG));
        binding.khungLoc.setVisibility(View.VISIBLE);
        binding.chipLoc.setOnCheckedStateChangeListener((group, ids) -> {
            if (!ids.isEmpty()) {
                loc = (int) group.findViewById(ids.get(0)).getTag();
                apLoc();
            }
        });
        taiDuLieu();
    }

    @Override
    public void onSaveInstanceState(@NonNull Bundle outState) {
        super.onSaveInstanceState(outState);
        outState.putInt("loc", loc);
    }

    private void themChip(int giaTri, String text) {
        Chip chip = (Chip) getLayoutInflater().inflate(R.layout.chip_loc, binding.chipLoc, false);
        chip.setId(View.generateViewId());
        chip.setTag(giaTri);
        chip.setText(text);
        chip.setChecked(giaTri == loc);
        binding.chipLoc.addView(chip);
    }

    private void taiDuLieu() {
        binding.swipe.setRefreshing(true);
        ApartmentRepository apartments = new ApartmentRepository(requireContext());
        BillingRepository billing = new BillingRepository(requireContext());
        Async.run(() -> NguoiO.gom(apartments.danhSach(), billing.congNo()), new Async.Callback<List<NguoiO>>() {
            @Override
            public void onSuccess(List<NguoiO> result) {
                if (binding == null) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                tatCa = result;
                apLoc();
            }

            @Override
            public void onError(Exception error) {
                if (binding == null || Ui.hetPhien(requireActivity(), error)) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                if (adapter.getItemCount() == 0) {
                    hienTrangThai(getString(R.string.keo_thu_lai, ApiException.thongBao(error)));
                }
            }
        });
    }

    private void apLoc() {
        if (binding == null) {
            return;
        }
        String tuKhoa = String.valueOf(binding.edtTim.getText());
        List<NguoiO> rows = new ArrayList<>();
        int soNo = 0;
        for (NguoiO nguoi : tatCa) {
            boolean no = !nguoi.thangNo.isEmpty();
            soNo += no ? 1 : 0;
            if ((loc == 0 || (loc == DANG_NO ? no : nguoi.noTrenNguong())) && nguoi.khop(tuKhoa)) {
                rows.add(nguoi);
            }
        }
        adapter.setData(rows);
        binding.txtTongQuan.setText(rows.size() == tatCa.size()
                ? getString(R.string.tong_nguoi_o, tatCa.size(), soNo)
                : getString(R.string.tong_nguoi_o_loc, rows.size(), tatCa.size()));
        hienTrangThai(tatCa.isEmpty() ? getString(R.string.chua_co_nguoi_o)
                : rows.isEmpty() ? getString(R.string.khong_co_nguoi_phu_hop) : null);
    }

    private void hienNguoi(ItemCardBinding b, NguoiO nguoi) {
        b.txtTieuDe.setText(nguoi.thongTin.hoTen);
        b.txtChiTiet.setText(ResidentDetailActivity.canHo(requireContext(), nguoi));
        b.txtPhu.setText(ResidentDetailActivity.no(requireContext(), nguoi));
        ResidentDetailActivity.nhanNo(b.txtNhan, nguoi);
        b.getRoot().setOnClickListener(v ->
                moChiTiet.launch(ResidentDetailActivity.intent(requireContext(), nguoi.thongTin.id)));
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
