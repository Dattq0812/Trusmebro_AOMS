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

import com.google.android.material.dialog.MaterialAlertDialogBuilder;
import com.google.android.material.snackbar.Snackbar;

import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.data.ApartmentRepository;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.NhapStore;
import vn.trusmebro.aoms.admin.data.ServiceRepository;
import vn.trusmebro.aoms.admin.databinding.FragmentListBinding;
import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.ThongBao;

/** Drafts saved on this phone, then the notifications sent, newest first, with how many residents received each. */
public class NotificationsFragment extends Fragment {
    private FragmentListBinding binding;

    private final CardAdapter<ThongBao> adapter = new CardAdapter<>((b, tb) -> {
        b.txtTieuDe.setText(tb.tieuDe);
        b.txtChiTiet.setText(tb.noiDung);
        b.txtNhan.setVisibility(View.VISIBLE);
        if (tb.maNhap == null) {
            Ui.nhan(b.txtNhan, getString(R.string.da_gui), R.color.status_ok_bg, R.color.status_ok_fg);
            b.txtPhu.setText(getString(R.string.thong_bao_phu, phamVi(tb), tb.soNguoiNhan, Ui.thoiGianTuServer(tb.taoLuc)));
            return;
        }
        Ui.nhan(b.txtNhan, getString(R.string.nhap_chua_gui), R.color.status_warn_bg, R.color.status_warn_fg);
        if (tb.tieuDe.isEmpty()) {
            b.txtTieuDe.setText(R.string.chua_co_tieu_de);
        }
        b.txtPhu.setText(Ui.cham(phamVi(tb), getString(R.string.luu_luc, Ui.thoiGianTuServer(tb.taoLuc))));
        b.layoutNut.setVisibility(View.VISIBLE);
        b.btnPhu.setText(R.string.xoa);
        b.btnPhu.setOnClickListener(v -> xoaNhap(tb));
        b.btnChinh.setText(R.string.sua_va_gui);
        b.btnChinh.setOnClickListener(v -> moNhap(tb));
        b.getRoot().setOnClickListener(v -> moNhap(tb));
    });

    private final ActivityResultLauncher<Intent> moForm = registerForActivityResult(
            new ActivityResultContracts.StartActivityForResult(), result -> {
                if (result.getResultCode() == Activity.RESULT_OK && binding != null) {
                    int soNguoi = result.getData() == null ? 0 : result.getData().getIntExtra(NotificationFormActivity.KET_QUA, 0);
                    Snackbar.make(binding.getRoot(), getString(R.string.da_gui_den, soNguoi), Snackbar.LENGTH_LONG)
                            .setAnchorView(binding.fab).show();
                    taiDuLieu();
                } else if (result.getResultCode() == NotificationFormActivity.DA_LUU_NHAP && binding != null) {
                    hien();
                }
            });

    private List<ThongBao> daGui = Collections.emptyList();

    private void moNhap(ThongBao tb) {
        moForm.launch(NotificationFormActivity.suaNhap(requireContext(), tb.maNhap));
    }

    private void xoaNhap(ThongBao tb) {
        new MaterialAlertDialogBuilder(requireContext())
                .setTitle(R.string.xoa_nhap_hoi)
                .setMessage(tb.tieuDe.isEmpty() ? tb.noiDung : tb.tieuDe)
                .setNegativeButton(R.string.huy, null)
                .setPositiveButton(R.string.xoa, (d, w) -> {
                    new NhapStore(requireContext()).xoa(tb.maNhap);
                    hien();
                })
                .show();
    }

    private void hien() {
        List<ThongBao> rows = new NhapStore(requireContext()).danhSach();
        int soNhap = rows.size();
        rows.addAll(daGui);
        adapter.setData(rows);
        binding.txtTomTat.setText(Ui.cham(soNhap == 0 ? null : getString(R.string.so_nhap, soNhap),
                getString(R.string.so_thong_bao, daGui.size())));
        hienTrangThai(rows.isEmpty() ? getString(R.string.chua_gui_thong_bao) : null);
    }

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
                daGui = rows;
                hien();
            }

            @Override
            public void onError(Exception error) {
                if (binding == null || Ui.hetPhien(requireActivity(), error)) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                daGui = Collections.emptyList();
                hien();
                binding.txtTomTat.setText("");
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
