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
import androidx.recyclerview.widget.GridLayoutManager;

import com.google.android.material.snackbar.Snackbar;

import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.data.ApartmentRepository;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.ServiceRepository;
import vn.trusmebro.aoms.admin.databinding.FragmentListBinding;
import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.ThongBao;

/** Notifications the management has sent, newest first, with how many residents received each. */
public class NotificationsFragment extends Fragment {
    private FragmentListBinding binding;

    private final CardAdapter<ThongBao> adapter = new CardAdapter<>((b, tb) -> {
        b.txtTieuDe.setText(tb.tieuDe);
        b.txtChiTiet.setText(tb.noiDung);
        b.txtPhu.setText(getString(R.string.thong_bao_phu, phamVi(tb), tb.soNguoiNhan, Ui.thoiGianTuServer(tb.taoLuc)));
    });

    private final ActivityResultLauncher<Intent> moForm = registerForActivityResult(
            new ActivityResultContracts.StartActivityForResult(), result -> {
                if (result.getResultCode() == Activity.RESULT_OK && binding != null) {
                    int soNguoi = result.getData() == null ? 0 : result.getData().getIntExtra(NotificationFormActivity.KET_QUA, 0);
                    Snackbar.make(binding.getRoot(), getString(R.string.da_gui_den, soNguoi), Snackbar.LENGTH_LONG)
                            .setAnchorView(binding.fab).show();
                    taiDuLieu();
                }
            });

    /** Names for the ids a notification targets (the list only returns ids). */
    private final Map<Integer, String> tenToaNha = new HashMap<>();
    private final Map<Integer, String> maCanHo = new HashMap<>();

    private String phamVi(ThongBao tb) {
        if (ThongBao.TOA_NHA.equals(tb.phamVi)) {
            String ten = tenToaNha.get(tb.toaNhaId);
            return ten == null ? getString(R.string.toa_nha_so, tb.toaNhaId) : ten;
        }
        if (ThongBao.CAN_HO.equals(tb.phamVi)) {
            String ma = maCanHo.get(tb.canHoId);
            return getString(R.string.can_x, ma == null ? "#" + tb.canHoId : ma);
        }
        return getString(R.string.toan_khu);
    }

    @Override
    public View onCreateView(@NonNull LayoutInflater inflater, @Nullable ViewGroup container, @Nullable Bundle state) {
        binding = FragmentListBinding.inflate(inflater, container, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle state) {
        binding.recycler.setLayoutManager(new GridLayoutManager(requireContext(), Ui.soCot(view)));
        binding.recycler.setAdapter(adapter);
        binding.fab.setVisibility(View.VISIBLE);
        binding.fab.setText(R.string.gui_thong_bao);
        binding.fab.setOnClickListener(v -> moForm.launch(new Intent(requireContext(), NotificationFormActivity.class)));
        binding.swipe.setOnRefreshListener(this::taiDuLieu);
        taiDuLieu();
    }

    private void taiDuLieu() {
        binding.swipe.setRefreshing(true);
        binding.txtTrangThai.setVisibility(View.GONE);
        ServiceRepository services = new ServiceRepository(requireContext());
        ApartmentRepository apartments = new ApartmentRepository(requireContext());
        Async.run(() -> {
            List<ThongBao> rows = services.thongBao();
            if (maCanHo.isEmpty()) {
                for (CanHo canHo : apartments.danhSach()) {
                    maCanHo.put(canHo.id, canHo.maCanHo);
                    tenToaNha.put(canHo.toaNhaId, canHo.tenToaNha);
                }
            }
            return rows;
        }, new Async.Callback<List<ThongBao>>() {
            @Override
            public void onSuccess(List<ThongBao> rows) {
                if (binding == null) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                adapter.setData(rows);
                binding.txtTomTat.setText(getString(R.string.so_thong_bao, rows.size()));
                hienTrangThai(rows.isEmpty() ? getString(R.string.chua_gui_thong_bao) : null);
            }

            @Override
            public void onError(Exception error) {
                if (binding == null || Ui.hetPhien(requireActivity(), error)) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                adapter.setData(Collections.emptyList());
                hienTrangThai(getString(R.string.keo_thu_lai, ApiException.thongBao(error)));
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
