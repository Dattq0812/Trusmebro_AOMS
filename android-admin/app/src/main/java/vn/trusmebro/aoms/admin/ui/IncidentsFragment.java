package vn.trusmebro.aoms.admin.ui;

import android.content.Intent;
import android.os.Bundle;
import android.text.TextUtils;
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

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.IncidentRepository;
import vn.trusmebro.aoms.admin.data.Session;
import vn.trusmebro.aoms.admin.databinding.FragmentListBinding;
import vn.trusmebro.aoms.admin.model.SuCo;

/**
 * Incidents filtered by status and by the day they were reported.
 * Managers see every incident; technicians see only those assigned to them (the backend scopes GET /api/su-co by role). Tapping one opens its detail and actions.
 */
public class IncidentsFragment extends Fragment {
    private FragmentListBinding binding;
    private IncidentRepository repository;
    private boolean quanLy;
    private final LocNgay locNgay = new LocNgay();
    /** Counts loads so a slow answer for an earlier filter is dropped. */
    private int lanTai;
    /** Index into the filter chips: 0 = all, then SuCo.TRANG_THAI. */
    private int loc;
    /** "Name #id" of technicians seen in the list, offered when assigning. */
    private String kyThuatDaBiet = "";

    private final ActivityResultLauncher<Intent> moChiTiet = registerForActivityResult(
            new ActivityResultContracts.StartActivityForResult(), result -> {
                if (result.getResultCode() == android.app.Activity.RESULT_OK && binding != null) {
                    taiDuLieu();
                }
            });

    private final CardAdapter<SuCo> adapter = new CardAdapter<>((b, suCo) -> {
        b.txtTieuDe.setText(suCo.tieuDe);
        Ui.nhanSuCo(b.txtNhan, suCo.trangThai);
        b.txtChiTiet.setText(Ui.cham(suCo.maCanHo, suCo.tenToaNha, suCo.danhMuc));
        b.txtPhu.setText(getString(R.string.bao_luc_ky_thuat, Ui.thoiGianTuServer(suCo.taoLuc),
                suCo.tenNhanVien == null ? getString(R.string.chua_phan_cong) : getString(R.string.ky_thuat_x, suCo.tenNhanVien)));
        b.getRoot().setOnClickListener(v -> moChiTiet.launch(
                IncidentDetailActivity.intent(requireContext(), suCo.id, kyThuatDaBiet)));
    });

    @Override
    public View onCreateView(@NonNull LayoutInflater inflater, @Nullable ViewGroup container, @Nullable Bundle state) {
        binding = FragmentListBinding.inflate(inflater, container, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle state) {
        repository = new IncidentRepository(requireContext());
        quanLy = Session.QUAN_LY.equals(new Session(requireContext()).vaiTro());
        loc = state == null ? 0 : state.getInt("loc");
        binding.recycler.setLayoutManager(new GridLayoutManager(requireContext(), Ui.soCot(view)));
        binding.recycler.setAdapter(adapter);

        binding.khungLoc.setVisibility(View.VISIBLE);
        themChip(0, getString(R.string.tat_ca));
        for (int i = 0; i < SuCo.TRANG_THAI.length; i++) {
            themChip(i + 1, SuCo.nhanTrangThai(SuCo.TRANG_THAI[i]));
        }
        binding.chipLoc.setOnCheckedStateChangeListener((group, ids) -> {
            if (ids.isEmpty()) {
                return;
            }
            loc = (int) group.findViewById(ids.get(0)).getTag();
            taiDuLieu();
        });
        binding.chipNgay.setVisibility(View.VISIBLE);
        locNgay.gan(binding.chipNgay, getChildFragmentManager(), state, this::taiDuLieu);
        binding.swipe.setOnRefreshListener(this::taiDuLieu);
        taiDuLieu();
    }

    private void themChip(int index, String text) {
        Chip chip = (Chip) getLayoutInflater().inflate(R.layout.chip_loc, binding.chipLoc, false);
        chip.setId(View.generateViewId());
        chip.setTag(index);
        chip.setText(text);
        chip.setChecked(index == loc);
        binding.chipLoc.addView(chip);
    }

    @Override
    public void onSaveInstanceState(@NonNull Bundle outState) {
        super.onSaveInstanceState(outState);
        outState.putInt("loc", loc);
        locNgay.luu(outState);
    }

    private void taiDuLieu() {
        int lan = ++lanTai;
        String trangThai = loc == 0 ? null : SuCo.TRANG_THAI[loc - 1];
        binding.swipe.setRefreshing(true);
        hienTrangThai(null);
        // ponytail: GET /api/su-co has no date filter, so the days are filtered on the phone.
        Async.run(() -> {
            List<SuCo> rows = repository.danhSach(trangThai);
            rows.removeIf(sc -> !locNgay.khop(sc.taoLuc));
            return rows;
        }, new Async.Callback<List<SuCo>>() {
            @Override
            public void onSuccess(List<SuCo> rows) {
                if (binding == null || lan != lanTai) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                adapter.setData(rows);
                ghiNhoKyThuat(rows);
                binding.txtTomTat.setText(getString(quanLy ? R.string.so_su_co : R.string.so_su_co_duoc_giao, rows.size()));
                hienTrangThai(rows.isEmpty() ? getString(R.string.khong_co_su_co) : null);
            }

            @Override
            public void onError(Exception error) {
                if (binding == null || Ui.hetPhien(requireActivity(), error) || lan != lanTai) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                binding.txtTomTat.setText("");
                adapter.setData(java.util.Collections.emptyList());
                hienTrangThai(getString(R.string.keo_thu_lai, ApiException.thongBao(error)));
            }
        });
    }

    // ponytail: the backend has no "list technicians" endpoint, so only technicians already seen on
    // incidents are suggested; a new one is assigned by the ID shown when their account was created.
    private void ghiNhoKyThuat(List<SuCo> rows) {
        Map<Integer, String> kyThuat = new LinkedHashMap<>();
        for (SuCo suCo : rows) {
            if (suCo.nhanVienId != null) {
                kyThuat.put(suCo.nhanVienId, suCo.tenNhanVien + " #" + suCo.nhanVienId);
            }
        }
        if (!kyThuat.isEmpty()) {
            kyThuatDaBiet = TextUtils.join(", ", kyThuat.values());
        }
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
