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

import com.google.android.material.dialog.MaterialAlertDialogBuilder;
import com.google.android.material.snackbar.Snackbar;
import com.google.android.material.tabs.TabLayout;
import com.google.android.material.textfield.TextInputLayout;
import com.google.android.material.timepicker.MaterialTimePicker;
import com.google.android.material.timepicker.TimeFormat;

import java.text.ParseException;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.billing.KiemTra;
import vn.trusmebro.aoms.admin.data.ApartmentRepository;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.ServiceRepository;
import vn.trusmebro.aoms.admin.databinding.DialogFacilityBinding;
import vn.trusmebro.aoms.admin.databinding.DialogSlotBinding;
import vn.trusmebro.aoms.admin.databinding.FragmentListBinding;
import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.DangKy;
import vn.trusmebro.aoms.admin.model.TienIch;

/**
 * Residents' services for the manager: facilities and their bookable time slots (capacity is
 * enforced by the backend in a transaction), then elevator, service and visitor registrations.
 */
public class ServicesFragment extends Fragment {
    private static final String[] LOAI = {null, ServiceRepository.THANG_MAY, ServiceRepository.DICH_VU,
            ServiceRepository.KHACH_THAM};

    private FragmentListBinding binding;
    private ServiceRepository repository;
    private int tab;
    /** Building name → id, from the apartment list (there is no /toa-nha endpoint). */
    private final Map<String, Integer> toaNha = new LinkedHashMap<>();

    private final CardAdapter<TienIch> tienIchAdapter = new CardAdapter<>(this::hienTienIch);
    private final CardAdapter<DangKy> dangKyAdapter = new CardAdapter<>(this::hienDangKy);

    private interface Viec {
        void chay() throws Exception;
    }

    @Override
    public View onCreateView(@NonNull LayoutInflater inflater, @Nullable ViewGroup container, @Nullable Bundle state) {
        binding = FragmentListBinding.inflate(inflater, container, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle state) {
        repository = new ServiceRepository(requireContext());
        tab = state == null ? 0 : state.getInt("tab");
        binding.recycler.setLayoutManager(new GridLayoutManager(requireContext(), Ui.soCot(view)));
        binding.tabs.setVisibility(View.VISIBLE);
        for (int text : new int[]{R.string.tab_tien_ich, R.string.tab_thang_may, R.string.tab_dich_vu, R.string.tab_khach_tham}) {
            binding.tabs.addTab(binding.tabs.newTab().setText(text), false);
        }
        binding.tabs.selectTab(binding.tabs.getTabAt(tab));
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
        binding.fab.setText(R.string.them_tien_ich);
        binding.fab.setOnClickListener(v -> themTienIch());
        binding.swipe.setOnRefreshListener(this::taiDuLieu);
        taiDuLieu();
    }

    @Override
    public void onSaveInstanceState(@NonNull Bundle outState) {
        super.onSaveInstanceState(outState);
        outState.putInt("tab", tab);
    }

    private void taiDuLieu() {
        int dangTab = tab;
        binding.swipe.setRefreshing(true);
        binding.fab.setVisibility(dangTab == 0 ? View.VISIBLE : View.GONE);
        hienTrangThai(null);
        if (dangTab == 0) {
            binding.recycler.setAdapter(tienIchAdapter);
            ApartmentRepository canHoRepo = new ApartmentRepository(requireContext());
            Async.run(() -> {
                if (toaNha.isEmpty()) {
                    for (CanHo canHo : canHoRepo.danhSach()) {
                        toaNha.put(canHo.tenToaNha, canHo.toaNhaId);
                    }
                }
                return repository.tienIch();
            }, new Callback<List<TienIch>>(dangTab) {
                @Override
                void hien(List<TienIch> rows) {
                    tienIchAdapter.setData(rows);
                    binding.txtTomTat.setText(getString(R.string.so_tien_ich, rows.size()));
                    hienTrangThai(rows.isEmpty() ? getString(R.string.chua_co_tien_ich) : null);
                }
            });
        } else {
            // Rows are bound per tab type: drop the previous tab's rows before the new ones arrive.
            dangKyAdapter.setData(Collections.emptyList());
            binding.recycler.setAdapter(dangKyAdapter);
            Async.run(() -> repository.dangKy(LOAI[dangTab]), new Callback<List<DangKy>>(dangTab) {
                @Override
                void hien(List<DangKy> rows) {
                    dangKyAdapter.setData(rows);
                    int cho = 0;
                    for (DangKy row : rows) {
                        cho += "CHO_DUYET".equals(row.trangThai) ? 1 : 0;
                    }
                    binding.txtTomTat.setText(dangTab == 3 ? getString(R.string.so_dang_ky, rows.size())
                            : getString(R.string.so_dang_ky_cho, rows.size(), cho));
                    hienTrangThai(rows.isEmpty() ? getString(R.string.khong_co_du_lieu) : null);
                }
            });
        }
    }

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
            if (binding == null || Ui.hetPhien(requireActivity(), error) || tab != forTab) {
                return;
            }
            binding.swipe.setRefreshing(false);
            binding.txtTomTat.setText("");
            tienIchAdapter.setData(Collections.emptyList());
            dangKyAdapter.setData(Collections.emptyList());
            hienTrangThai(getString(R.string.keo_thu_lai, ApiException.thongBao(error)));
        }
    }

    // --- Rows ---

    private void hienTienIch(vn.trusmebro.aoms.admin.databinding.ItemCardBinding b, TienIch ti) {
        b.txtTieuDe.setText(ti.ten);
        if (ti.dangHoatDong) {
            Ui.nhan(b.txtNhan, getString(R.string.dang_mo), R.color.status_ok_bg, R.color.status_ok_fg);
        } else {
            Ui.nhan(b.txtNhan, getString(R.string.tam_ngung), R.color.status_muted_bg, R.color.status_muted_fg);
        }
        b.txtNhan.setVisibility(View.VISIBLE);
        b.txtChiTiet.setText(getString(R.string.toa_suc_chua, tenToaNha(ti.toaNhaId), ti.sucChua)
                + (ti.moTa == null || ti.moTa.isEmpty() ? "" : "\n" + ti.moTa));
        StringBuilder khung = new StringBuilder();
        for (TienIch.KhungGio kg : ti.khungGio) {
            if (khung.length() > 0) khung.append('\n');
            khung.append(Ui.thoiGianTuServer(kg.batDau)).append("–").append(Ui.thoiGianTuServer(kg.ketThuc).substring(11))
                    .append(getString(kg.conTrong <= 0 ? R.string.da_dat_het_cho : R.string.da_dat, kg.daDat, kg.sucChua));
        }
        b.txtPhu.setText(khung.length() == 0 ? getString(R.string.chua_co_khung_gio) : khung);
        if (ti.dangHoatDong) {
            b.layoutNut.setVisibility(View.VISIBLE);
            b.btnPhu.setVisibility(View.GONE);
            b.btnChinh.setText(R.string.them_khung_gio);
            b.btnChinh.setOnClickListener(v -> themKhungGio(ti));
        }
    }

    private void hienDangKy(vn.trusmebro.aoms.admin.databinding.ItemCardBinding b, DangKy dk) {
        String loai = LOAI[tab];
        if (ServiceRepository.KHACH_THAM.equals(loai)) {
            b.txtTieuDe.setText(dk.tenKhach);
            b.txtChiTiet.setText(getString(R.string.khach_den_can, dk.maCanHo) + (dk.giayTo == null ? "" : getString(R.string.giay_to_x, dk.giayTo))
                    + "\n" + getString(R.string.tu_den, Ui.thoiGianTuServer(dk.batDau), Ui.thoiGianTuServer(dk.ketThuc)));
        } else if (ServiceRepository.THANG_MAY.equals(loai)) {
            Ui.nhanDuyet(b.txtNhan, dk.trangThai);
            b.txtTieuDe.setText(getString(R.string.can_chuyen_do, dk.maCanHo));
            b.txtChiTiet.setText(getString(R.string.ngay_gio, Ui.ngayTuServer(dk.ngayChuyen), Ui.gio(dk.gioBatDau), Ui.gio(dk.gioKetThuc)));
        } else {
            Ui.nhanDuyet(b.txtNhan, dk.trangThai);
            b.txtTieuDe.setText(dk.tenDichVu);
            b.txtChiTiet.setText(getString(R.string.can_x, dk.maCanHo) + (dk.moTa == null || dk.moTa.isEmpty() ? "" : "\n" + dk.moTa));
        }
        b.txtPhu.setText((dk.ghiChu == null || dk.ghiChu.isEmpty() ? "" : getString(R.string.ghi_chu_x, dk.ghiChu) + "\n")
                + getString(R.string.gui_luc, Ui.thoiGianTuServer(dk.taoLuc)));
        if ("CHO_DUYET".equals(dk.trangThai)) {
            b.layoutNut.setVisibility(View.VISIBLE);
            b.btnPhu.setText(R.string.tu_choi);
            b.btnChinh.setText(R.string.duyet);
            b.btnPhu.setOnClickListener(v -> quyetDinh(loai, dk, false, b.txtTieuDe.getText()));
            b.btnChinh.setOnClickListener(v -> quyetDinh(loai, dk, true, b.txtTieuDe.getText()));
        }
    }

    private String tenToaNha(int id) {
        for (Map.Entry<String, Integer> e : toaNha.entrySet()) {
            if (e.getValue() == id) return e.getKey();
        }
        return getString(R.string.toa_so, id);
    }

    // --- Actions ---

    private void quyetDinh(String loai, DangKy dk, boolean duyet, CharSequence moTa) {
        new MaterialAlertDialogBuilder(requireContext())
                .setTitle(duyet ? R.string.duyet_dang_ky_hoi : R.string.tu_choi_dang_ky_hoi)
                .setMessage(getString(R.string.quyet_dinh_mo_ta, moTa))
                .setNegativeButton(R.string.huy, null)
                .setPositiveButton(duyet ? R.string.duyet : R.string.tu_choi, (d, w) ->
                        luu(() -> repository.quyetDinh(loai, dk.id, duyet), getString(duyet ? R.string.da_duyet : R.string.da_tu_choi), null, null))
                .show();
    }

    private void themTienIch() {
        if (toaNha.isEmpty()) {
            Snackbar.make(binding.getRoot(), R.string.chua_tai_toa_nha, Snackbar.LENGTH_LONG).show();
            return;
        }
        DialogFacilityBinding form = DialogFacilityBinding.inflate(getLayoutInflater());
        List<String> ten = new ArrayList<>(toaNha.keySet());
        form.edtToaNha.setSimpleItems(ten.toArray(new String[0]));
        if (ten.size() == 1) {
            form.edtToaNha.setText(ten.get(0), false);
        }
        form.edtToaNha.setOnItemClickListener((p, v, pos, id) -> form.layoutToaNha.setError(null));
        Ui.xoaLoiKhiSua(form.layoutTen, form.layoutSucChua);
        Ui.hopThoaiForm(requireContext(), getString(R.string.them_tien_ich), form.getRoot(), R.string.luu, dialog -> {
            Integer toaNhaId = toaNha.get(String.valueOf(form.edtToaNha.getText()));
            String tenTienIch = Ui.chu(form.layoutTen);
            String moTa = Ui.chu(form.layoutMoTa);
            String sucChua = Ui.chu(form.layoutSucChua);
            form.layoutToaNha.setError(toaNhaId == null ? getString(R.string.chon_toa_nha) : null);
            form.layoutTen.setError(KiemTra.batBuoc(tenTienIch, getString(R.string.ten_tien_ich), 100));
            form.layoutSucChua.setError(KiemTra.sucChua(sucChua, 10000));
            if (!Ui.hopLe(form.layoutToaNha, form.layoutTen, form.layoutSucChua)) {
                return false;
            }
            luu(() -> repository.taoTienIch(toaNhaId, tenTienIch, moTa.isEmpty() ? null : moTa, Integer.parseInt(sucChua)),
                    getString(R.string.da_them_x, tenTienIch), dialog, form.layoutTen);
            return false;
        });
    }

    /** A slot: one day, start and end time (device-local), capacity up to the facility's. */
    private void themKhungGio(TienIch ti) {
        DialogSlotBinding form = DialogSlotBinding.inflate(getLayoutInflater());
        String[] ngay = {null};
        int[][] gio = {null, null}; // {hour, minute} for start and end
        form.edtSucChua.setText(String.valueOf(ti.sucChua));
        form.layoutSucChua.setHelperText(getString(R.string.toi_da_suc_chua, ti.sucChua));
        View.OnClickListener chonNgay = v -> Ui.chonNgay(getChildFragmentManager(), getString(R.string.ngay), ngay[0], iso -> {
            ngay[0] = iso;
            form.edtNgay.setText(Ui.hienNgay(iso));
            form.layoutNgay.setError(null);
        });
        form.edtNgay.setOnClickListener(chonNgay);
        form.layoutNgay.setEndIconOnClickListener(chonNgay);
        chonGio(form.layoutBatDau, gio, 0, 18);
        chonGio(form.layoutKetThuc, gio, 1, 19);
        Ui.xoaLoiKhiSua(form.layoutSucChua);
        Ui.hopThoaiForm(requireContext(), getString(R.string.them_khung_gio) + " · " + ti.ten, form.getRoot(), R.string.luu, dialog -> {
            form.layoutNgay.setError(ngay[0] == null ? getString(R.string.chon_ngay) : null);
            form.layoutBatDau.setError(gio[0] == null ? getString(R.string.chon_gio) : null);
            form.layoutKetThuc.setError(gio[1] == null ? getString(R.string.chon_gio) : null);
            String sucChua = Ui.chu(form.layoutSucChua);
            form.layoutSucChua.setError(KiemTra.sucChua(sucChua, ti.sucChua));
            if (!Ui.hopLe(form.layoutNgay, form.layoutBatDau, form.layoutKetThuc, form.layoutSucChua)) {
                return false;
            }
            String batDau = isoCoMuiGio(ngay[0], gio[0]);
            String ketThuc = isoCoMuiGio(ngay[0], gio[1]);
            String loi = KiemTra.khungGio(millis(batDau), millis(ketThuc), System.currentTimeMillis());
            if (loi != null) {
                form.layoutKetThuc.setError(loi.contains("kết thúc") ? loi : null);
                form.layoutBatDau.setError(loi.contains("kết thúc") ? null : loi);
                return false;
            }
            luu(() -> repository.taoKhungGio(ti.id, batDau, ketThuc, Integer.parseInt(sucChua)),
                    getString(R.string.da_them_khung_gio, ti.ten), dialog, form.layoutSucChua);
            return false;
        });
    }

    private void chonGio(TextInputLayout layout, int[][] gio, int index, int macDinh) {
        View.OnClickListener open = v -> {
            MaterialTimePicker picker = new MaterialTimePicker.Builder()
                    .setTimeFormat(TimeFormat.CLOCK_24H)
                    .setHour(gio[index] == null ? macDinh : gio[index][0])
                    .setMinute(gio[index] == null ? 0 : gio[index][1])
                    .setTitleText(layout.getHint())
                    .build();
            picker.addOnPositiveButtonClickListener(x -> {
                gio[index] = new int[]{picker.getHour(), picker.getMinute()};
                layout.getEditText().setText(String.format(Locale.US, "%02d:%02d", picker.getHour(), picker.getMinute()));
                layout.setError(null);
            });
            picker.show(getChildFragmentManager(), "gio" + index);
        };
        layout.getEditText().setOnClickListener(open);
        layout.setEndIconOnClickListener(open);
    }

    /** The backend needs an explicit zone: device-local date + time → "2026-12-20T18:00:00+07:00". */
    static String isoCoMuiGio(String ngayIso, int[] gio) {
        try {
            java.util.Date local = new SimpleDateFormat("yyyy-MM-dd HH:mm", Locale.US)
                    .parse(ngayIso + String.format(Locale.US, " %02d:%02d", gio[0], gio[1]));
            return new SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ssXXX", Locale.US).format(local);
        } catch (ParseException e) {
            throw new IllegalArgumentException(e);
        }
    }

    private static long millis(String isoCoMuiGio) {
        try {
            return new SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ssXXX", Locale.US).parse(isoCoMuiGio).getTime();
        } catch (ParseException e) {
            throw new IllegalArgumentException(e);
        }
    }

    /** Runs a change and reloads. With a form dialog, a refusal is shown on {@code noiBaoLoi} and the dialog stays. */
    private void luu(Viec viec, String thanhCong, AlertDialog dialog, TextInputLayout noiBaoLoi) {
        binding.swipe.setRefreshing(true);
        if (dialog != null) {
            dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(false);
        }
        Async.run(() -> {
            viec.chay();
            return true;
        }, new Async.Callback<Boolean>() {
            @Override
            public void onSuccess(Boolean ok) {
                if (dialog != null) {
                    dialog.dismiss();
                }
                if (binding == null) {
                    return;
                }
                Snackbar.make(binding.getRoot(), thanhCong, Snackbar.LENGTH_LONG).show();
                taiDuLieu();
            }

            @Override
            public void onError(Exception error) {
                if (binding == null || Ui.hetPhien(requireActivity(), error)) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                if (dialog != null && dialog.isShowing()) {
                    dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(true);
                    noiBaoLoi.setError(ApiException.thongBao(error));
                } else {
                    Snackbar.make(binding.getRoot(), ApiException.thongBao(error), Snackbar.LENGTH_LONG).show();
                    taiDuLieu();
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
