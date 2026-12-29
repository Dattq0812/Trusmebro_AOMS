package vn.trusmebro.aoms.admin.ui;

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

import com.google.android.material.chip.Chip;

import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.List;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.ContractRepository;
import vn.trusmebro.aoms.admin.databinding.FragmentListBinding;
import vn.trusmebro.aoms.admin.model.HopDong;

/** Every lease, filtered on the phone by status or by "about to end". New ones are made from an apartment. */
public class ContractsFragment extends Fragment {
    private static final String SAP_HET_HAN = "SAP_HET_HAN";
    private static final String LOC = "loc";

    private FragmentListBinding binding;
    private List<HopDong> tatCa = Collections.emptyList();
    /** "" = all, SAP_HET_HAN, or a HopDong status. */
    private String loc = "";

    private final ActivityResultLauncher<Intent> moChiTiet = registerForActivityResult(
            new ActivityResultContracts.StartActivityForResult(), result -> {
                if (result.getResultCode() == Activity.RESULT_OK && binding != null) {
                    tai();
                }
            });

    private final CardAdapter<HopDong> adapter = new CardAdapter<>((b, hd) -> {
        b.txtTieuDe.setText(Ui.cham(getString(R.string.can_x, hd.maCanHo), hd.tenNguoiThue));
        Integer con = hd.conNgay(Ui.homNayIso());
        if (con != null && con < 0) {
            b.txtNhan.setVisibility(View.VISIBLE);
            Ui.nhan(b.txtNhan, getString(R.string.da_het_han), R.color.status_bad_bg, R.color.status_bad_fg);
        } else if (hd.sapHetHan(Ui.homNayIso())) {
            b.txtNhan.setVisibility(View.VISIBLE);
            Ui.nhan(b.txtNhan, con == 0 ? getString(R.string.het_han_hom_nay) : getString(R.string.con_x_ngay, con),
                    R.color.status_warn_bg, R.color.status_warn_fg);
        } else {
            Ui.nhanHopDong(b.txtNhan, hd.trangThai);
        }
        b.txtChiTiet.setText(Ui.cham(hd.tenToaNha, getString(R.string.tien_moi_thang, Ui.tien(hd.tienThue))));
        b.txtPhu.setText(Ui.cham(hd.maHopDong, ContractDetailActivity.thoiHan(requireContext(), hd)));
        b.getRoot().setOnClickListener(v -> moChiTiet.launch(ContractDetailActivity.intent(requireContext(), hd.id)));
    });

    static ContractsFragment sapHetHan() {
        Bundle args = new Bundle();
        args.putString(LOC, SAP_HET_HAN);
        ContractsFragment fragment = new ContractsFragment();
        fragment.setArguments(args);
        return fragment;
    }

    @Override
    public View onCreateView(@NonNull LayoutInflater inflater, @Nullable ViewGroup container, @Nullable Bundle state) {
        binding = FragmentListBinding.inflate(inflater, container, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle state) {
        Bundle tu = state != null ? state : getArguments();
        loc = tu == null ? "" : tu.getString(LOC, "");
        Ui.luoi(binding.recycler);
        binding.recycler.setAdapter(adapter);
        binding.khungLoc.setVisibility(View.VISIBLE);
        themChip("", R.string.tat_ca);
        themChip(SAP_HET_HAN, R.string.sap_het_han);
        themChip(HopDong.DA_KY, R.string.da_ky);
        themChip(HopDong.NHAP, R.string.ban_nhap);
        themChip(HopDong.DA_CHAM_DUT, R.string.da_cham_dut);
        binding.chipLoc.setOnCheckedStateChangeListener((group, ids) -> {
            if (!ids.isEmpty()) {
                loc = (String) group.findViewById(ids.get(0)).getTag();
                apLoc();
            }
        });
        Ui.iconTrong(binding.txtTrangThai, R.drawable.ic_schedule);
        binding.swipe.setOnRefreshListener(this::tai);
        tai();
    }

    private void themChip(String giaTri, int ten) {
        Chip chip = (Chip) getLayoutInflater().inflate(R.layout.chip_loc, binding.chipLoc, false);
        chip.setId(View.generateViewId());
        chip.setTag(giaTri);
        chip.setText(ten);
        chip.setChecked(giaTri.equals(loc));
        binding.chipLoc.addView(chip);
    }

    @Override
    public void onSaveInstanceState(@NonNull Bundle outState) {
        super.onSaveInstanceState(outState);
        outState.putString(LOC, loc);
    }

    private void tai() {
        binding.swipe.setRefreshing(true);
        hienTrangThai(null);
        ContractRepository repository = new ContractRepository(requireContext());
        Async.run(repository::tatCa, new Async.Callback<List<HopDong>>() {
            @Override
            public void onSuccess(List<HopDong> rows) {
                if (binding == null) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                tatCa = rows;
                apLoc();
            }

            @Override
            public void onError(Exception error) {
                if (binding == null || Ui.hetPhien(requireActivity(), error)) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                tatCa = Collections.emptyList();
                apLoc();
                binding.txtTomTat.setText("");
                hienTrangThai(getString(R.string.keo_thu_lai, ApiException.thongBao(error)));
            }
        });
    }

    private void apLoc() {
        String homNay = Ui.homNayIso();
        List<HopDong> rows = new ArrayList<>();
        for (HopDong hd : tatCa) {
            if (loc.isEmpty() || (SAP_HET_HAN.equals(loc) ? hd.sapHetHan(homNay) : loc.equals(hd.trangThai))) {
                rows.add(hd);
            }
        }
        if (SAP_HET_HAN.equals(loc)) {
            rows.sort(Comparator.comparing(hd -> hd.conNgay(homNay)));
        }
        adapter.setData(rows);
        binding.txtTomTat.setText(getString(R.string.so_hop_dong, rows.size()));
        hienTrangThai(rows.isEmpty() ? getString(R.string.khong_co_hop_dong) : null);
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
