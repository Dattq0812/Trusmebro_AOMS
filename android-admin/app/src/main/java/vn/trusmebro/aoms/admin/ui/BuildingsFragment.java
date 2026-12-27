package vn.trusmebro.aoms.admin.ui;

import android.os.Bundle;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.appcompat.app.AlertDialog;
import androidx.fragment.app.Fragment;
import androidx.recyclerview.widget.GridLayoutManager;

import com.google.android.material.snackbar.Snackbar;

import java.util.List;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.billing.KiemTra;
import vn.trusmebro.aoms.admin.data.ApartmentRepository;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.databinding.DialogBuildingBinding;
import vn.trusmebro.aoms.admin.databinding.FragmentListBinding;
import vn.trusmebro.aoms.admin.model.ToaNha;

/** Buildings with their floor and apartment counts; tap one to edit it. */
public class BuildingsFragment extends Fragment {
    private FragmentListBinding binding;
    private ApartmentRepository repository;
    private final CardAdapter<ToaNha> adapter = new CardAdapter<>((b, toaNha) -> {
        b.txtTieuDe.setText(toaNha.ten);
        b.txtChiTiet.setText(Ui.cham(toaNha.soTang == 0 ? null : getString(R.string.so_tang, toaNha.soTang),
                getString(R.string.so_can_ho, toaNha.soCanHo)));
        b.txtPhu.setText(toaNha.diaChi);
        b.txtPhu.setVisibility(toaNha.diaChi == null || toaNha.diaChi.isEmpty() ? View.GONE : View.VISIBLE);
        b.getRoot().setOnClickListener(v -> moForm(toaNha));
    });

    @Override
    public View onCreateView(@NonNull LayoutInflater inflater, @Nullable ViewGroup container, @Nullable Bundle state) {
        binding = FragmentListBinding.inflate(inflater, container, false);
        // Before the view is attached: the FAB shrinks to its icon for good when it has no text by then.
        binding.fab.setText(R.string.them_toa_nha);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle state) {
        repository = new ApartmentRepository(requireContext());
        binding.recycler.setLayoutManager(new GridLayoutManager(requireContext(), Ui.soCot(view)));
        binding.recycler.setAdapter(adapter);
        binding.fab.setVisibility(View.VISIBLE);
        binding.fab.setOnClickListener(v -> moForm(null));
        binding.swipe.setOnRefreshListener(this::tai);
        tai();
    }

    private void tai() {
        binding.swipe.setRefreshing(true);
        Async.run(repository::toaNha, new Async.Callback<List<ToaNha>>() {
            @Override
            public void onSuccess(List<ToaNha> result) {
                if (binding == null) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                adapter.setData(result);
                binding.txtTomTat.setText(getString(R.string.so_toa_nha, result.size()));
                hienTrangThai(result.isEmpty() ? getString(R.string.chua_co_toa_nha) : null);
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

    /** cu = null adds a building. */
    private void moForm(ToaNha cu) {
        DialogBuildingBinding form = DialogBuildingBinding.inflate(getLayoutInflater());
        if (cu != null) {
            form.layoutTen.getEditText().setText(cu.ten);
            form.layoutDiaChi.getEditText().setText(cu.diaChi);
        }
        Ui.xoaLoiKhiSua(form.layoutTen, form.layoutDiaChi);
        Ui.hopThoaiForm(requireContext(), getString(cu == null ? R.string.them_toa_nha : R.string.sua_toa_nha), form.getRoot(),
                R.string.luu, dialog -> {
                    String ten = Ui.chu(form.layoutTen);
                    String diaChi = Ui.chu(form.layoutDiaChi);
                    form.layoutTen.setError(KiemTra.batBuoc(ten, getString(R.string.ten_toa_nha), 100));
                    form.layoutDiaChi.setError(KiemTra.batBuoc(diaChi, getString(R.string.dia_chi), 255));
                    if (Ui.hopLe(form.layoutTen, form.layoutDiaChi)) {
                        luu(dialog, form, cu, ten, diaChi);
                    }
                    return false;
                });
    }

    private void luu(AlertDialog dialog, DialogBuildingBinding form, ToaNha cu, String ten, String diaChi) {
        dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(false);
        Async.run(() -> cu == null ? repository.taoToaNha(ten, diaChi) : repository.suaToaNha(cu.id, ten, diaChi),
                new Async.Callback<ToaNha>() {
                    @Override
                    public void onSuccess(ToaNha result) {
                        dialog.dismiss();
                        if (binding == null) {
                            return;
                        }
                        Snackbar.make(binding.getRoot(), getString(R.string.da_luu_x, ten), Snackbar.LENGTH_SHORT)
                                .setAnchorView(binding.fab).show();
                        tai();
                    }

                    @Override
                    public void onError(Exception error) {
                        if (binding == null || !dialog.isShowing() || Ui.hetPhien(requireActivity(), error)) {
                            return;
                        }
                        dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(true);
                        form.layoutTen.setError(ApiException.thongBao(error));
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
