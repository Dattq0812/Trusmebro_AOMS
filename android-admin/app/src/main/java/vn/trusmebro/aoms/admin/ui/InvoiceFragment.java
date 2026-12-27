package vn.trusmebro.aoms.admin.ui;

import android.os.Bundle;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.fragment.app.Fragment;
import androidx.recyclerview.widget.GridLayoutManager;

import com.google.android.material.chip.Chip;
import com.google.android.material.datepicker.CalendarConstraints;
import com.google.android.material.datepicker.DateValidatorPointForward;
import com.google.android.material.datepicker.MaterialDatePicker;
import com.google.android.material.dialog.MaterialAlertDialogBuilder;
import com.google.android.material.snackbar.Snackbar;

import java.math.BigDecimal;
import java.text.ParseException;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.Collections;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.TimeZone;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.billing.TinhPhi;
import vn.trusmebro.aoms.admin.data.ApartmentRepository;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.BillingRepository;
import vn.trusmebro.aoms.admin.databinding.FragmentInvoiceBinding;
import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.KhoanPhi;

/** Monthly fee collection: pick month + due date, preview what each apartment owes, then create the invoices on the backend. */
public class InvoiceFragment extends Fragment {
    private static final TimeZone UTC = TimeZone.getTimeZone("UTC");

    private FragmentInvoiceBinding binding;
    private ApartmentRepository apartments;
    private BillingRepository billing;
    private final InvoiceLineAdapter adapter = new InvoiceLineAdapter();

    private List<CanHo> canHo = Collections.emptyList();
    private List<KhoanPhi> khoanPhi = Collections.emptyList();
    private Map<Integer, Map<Integer, BigDecimal>> soLuong = Collections.emptyMap();
    private Map<Integer, BigDecimal> daPhatHanh = Collections.emptyMap();
    private String thang;   // yyyy-MM
    String hanNop;          // yyyy-MM-dd
    /** Fee chip picked in "Biểu phí" (0 = all); the list then shows only that fee's building. */
    private int phiLoc;

    private static final class DuLieu {
        final String thang;
        final List<CanHo> canHo;
        final List<KhoanPhi> khoanPhi;
        final Map<Integer, Map<Integer, BigDecimal>> soLuong;
        final Map<Integer, BigDecimal> daPhatHanh;

        DuLieu(String thang, List<CanHo> canHo, List<KhoanPhi> khoanPhi,
               Map<Integer, Map<Integer, BigDecimal>> soLuong, Map<Integer, BigDecimal> daPhatHanh) {
            this.soLuong = soLuong;
            this.thang = thang;
            this.canHo = canHo;
            this.khoanPhi = khoanPhi;
            this.daPhatHanh = daPhatHanh;
        }
    }

    @Override
    public View onCreateView(@NonNull LayoutInflater inflater, @Nullable ViewGroup container, @Nullable Bundle state) {
        binding = FragmentInvoiceBinding.inflate(inflater, container, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle state) {
        apartments = new ApartmentRepository(requireContext());
        billing = new BillingRepository(requireContext());
        binding.recycler.setLayoutManager(new GridLayoutManager(requireContext(), Ui.soCot(view)));
        binding.recycler.setAdapter(adapter);
        binding.statSePhatHanh.txtNhan.setText(R.string.se_phat_hanh);
        binding.statDaPhatHanh.txtNhan.setText(R.string.da_phat_hanh);
        binding.statBoQua.txtNhan.setText(R.string.bo_qua);

        String[] months = Ui.thangGanDay(6);
        String[] nhan = new String[months.length];
        for (int i = 0; i < months.length; i++) {
            nhan[i] = Ui.thang(months[i]);
        }
        chonThang(state == null ? months[0] : state.getString("thang", months[0]));
        if (state != null && state.getString("hanNop") != null) {
            datHanNop(parseUtc(state.getString("hanNop"))); // keep the picked date, not the month's default
        }
        phiLoc = state == null ? 0 : state.getInt("phi");
        binding.chipsPhi.setOnCheckedStateChangeListener((group, ids) -> {
            if (!ids.isEmpty()) {
                phiLoc = (int) group.findViewById(ids.get(0)).getTag();
                apLoc();
            }
        });
        Ui.danhSachChon(binding.edtThang, nhan);
        binding.edtThang.setText(Ui.thang(thang), false);
        binding.edtThang.setOnItemClickListener((parent, v, position, id) -> {
            chonThang(months[position]);
            taiDuLieu();
        });

        binding.btnDoiHan.setOnClickListener(v -> chonHanNop());
        binding.btnChot.setOnClickListener(v -> xacNhan());
        binding.txtTrangThai.setOnClickListener(v -> taiDuLieu());
        taiDuLieu();
    }

    @Override
    public void onSaveInstanceState(@NonNull Bundle outState) {
        super.onSaveInstanceState(outState);
        if (thang != null) {
            outState.putString("thang", thang);
            outState.putString("hanNop", hanNop);
        }
        outState.putInt("phi", phiLoc);
    }

    private void taiDuLieu() {
        String thangTai = thang;
        dangTai(true);
        hienTrangThai(null);
        Async.run(() -> {
                    List<KhoanPhi> phi = billing.khoanPhi();
                    return new DuLieu(thangTai, apartments.danhSach(), phi, billing.soLuongTheoPhi(phi, thangTai),
                            billing.hoaDonDaPhatHanh(thangTai));
                },
                new Async.Callback<DuLieu>() {
                    @Override
                    public void onSuccess(DuLieu result) {
                        // Ignore a slow response for a month the user has already switched away from.
                        if (binding == null || !result.thang.equals(thang)) {
                            return;
                        }
                        canHo = result.canHo;
                        khoanPhi = result.khoanPhi;
                        soLuong = result.soLuong;
                        daPhatHanh = result.daPhatHanh;
                        hienKhoanPhi();
                        apLoc();
                        dangTai(false);
                        capNhatTongKet();
                        hienTrangThai(canHo.isEmpty() ? getString(R.string.chua_co_can_ho) : null);
                    }

                    @Override
                    public void onError(Exception error) {
                        if (binding == null || Ui.hetPhien(requireActivity(), error)) {
                            return;
                        }
                        canHo = Collections.emptyList();
                        apLoc();
                        dangTai(false);
                        capNhatTongKet();
                        hienTrangThai(getString(R.string.cham_thu_lai, ApiException.thongBao(error)));
                    }
                });
    }

    private void xacNhan() {
        String moTa = getString(R.string.chot_hoa_don_mo_ta, soSePhatHanh(), Ui.tien(tongSePhatHanh()), binding.txtHanNop.getText());
        int thieu = 0;
        for (CanHo item : canHo) {
            thieu += !daPhatHanh.containsKey(item.id) && !TinhPhi.chuaNhap(khoanPhi, item, soLuong).isEmpty() ? 1 : 0;
        }
        if (thieu > 0) {
            moTa += getString(R.string.chot_thieu_so_luong, thieu);
        }
        new MaterialAlertDialogBuilder(requireContext())
                .setTitle(getString(R.string.chot_hoa_don_hoi, Ui.thang(thang)))
                .setMessage(moTa)
                .setNegativeButton(R.string.huy, null)
                .setPositiveButton(R.string.chot_hoa_don, (dialog, which) -> chotHoaDon())
                .show();
    }

    private void chotHoaDon() {
        String thangChot = thang;
        String hanNopChot = hanNop;
        dangTai(true);
        Async.run(() -> billing.phatHanh(thangChot, hanNopChot), new Async.Callback<Integer>() {
            @Override
            public void onSuccess(Integer soHoaDon) {
                if (binding == null) {
                    return;
                }
                thongBao(soHoaDon > 0
                        ? getString(R.string.da_phat_hanh_x, soHoaDon, Ui.thang(thangChot))
                        : getString(R.string.khong_co_hoa_don_moi, Ui.thang(thangChot)));
                taiDuLieu();
            }

            @Override
            public void onError(Exception error) {
                if (binding == null || Ui.hetPhien(requireActivity(), error)) {
                    return;
                }
                dangTai(false);
                capNhatTongKet();
                thongBao(ApiException.thongBao(error));
            }
        });
    }

    private void chonThang(String value) {
        thang = value;
        datHanNop(hanMacDinh(value, MaterialDatePicker.todayInUtcMilliseconds()));
    }

    /** The 10th of the next month; for an old month whose 10th has passed, 10 days from today, so new invoices never start overdue. */
    static long hanMacDinh(String yyyyMm, long homNayUtc) {
        Calendar due = batDauThangUtc(yyyyMm);
        due.add(Calendar.MONTH, 1);
        due.set(Calendar.DAY_OF_MONTH, 10);
        if (due.getTimeInMillis() < homNayUtc) {
            due.setTimeInMillis(homNayUtc);
            due.add(Calendar.DAY_OF_MONTH, 10);
        }
        return due.getTimeInMillis();
    }

    /** Not before today: the backend refuses an invoice that is due before it is issued. */
    private void chonHanNop() {
        long somNhat = Math.max(batDauThangUtc(thang).getTimeInMillis(), MaterialDatePicker.todayInUtcMilliseconds());
        CalendarConstraints constraints = new CalendarConstraints.Builder()
                .setValidator(DateValidatorPointForward.from(somNhat))
                .build();
        MaterialDatePicker<Long> picker = MaterialDatePicker.Builder.datePicker()
                .setTitleText(R.string.han_nop)
                .setSelection(parseUtc(hanNop))
                .setCalendarConstraints(constraints)
                .build();
        picker.addOnPositiveButtonClickListener(this::xacNhanHanNop);
        picker.show(getChildFragmentManager(), "han_nop");
    }

    /** The due date goes on every invoice about to be sent, so it only changes after an explicit yes. */
    private void xacNhanHanNop(long utcMillis) {
        String moi = format("dd/MM/yyyy").format(utcMillis);
        if (moi.contentEquals(binding.txtHanNop.getText())) {
            return;
        }
        String moTa = getString(R.string.doi_han_nop_mo_ta, binding.txtHanNop.getText(), moi, soSePhatHanh(), soDaPhatHanh());
        long conNgay = (utcMillis - MaterialDatePicker.todayInUtcMilliseconds()) / 86_400_000L;
        if (conNgay <= 3) {
            moTa += getString(R.string.han_nop_gan, conNgay);
        }
        new MaterialAlertDialogBuilder(requireContext())
                .setTitle(getString(R.string.doi_han_nop_hoi, Ui.thang(thang)))
                .setMessage(moTa)
                .setNegativeButton(R.string.huy, null)
                .setPositiveButton(R.string.doi_han_nop, (dialog, which) -> {
                    datHanNop(utcMillis);
                    thongBao(getString(R.string.da_doi_han_nop, Ui.thang(thang), moi));
                })
                .show();
    }

    /** MaterialDatePicker works in UTC millis; keep every date conversion in UTC to avoid off-by-one days. */
    void datHanNop(long utcMillis) {
        hanNop = format("yyyy-MM-dd").format(utcMillis);
        binding.txtHanNop.setText(format("dd/MM/yyyy").format(utcMillis));
    }

    private void capNhatTongKet() {
        int soMoi = soSePhatHanh();
        int soDaCo = soDaPhatHanh();
        BigDecimal tong = tongSePhatHanh();
        binding.statSePhatHanh.txtGiaTri.setText(String.valueOf(soMoi));
        binding.statSePhatHanh.txtPhu.setText(Ui.tien(tong));
        binding.statDaPhatHanh.txtGiaTri.setText(String.valueOf(soDaCo));
        binding.statDaPhatHanh.txtPhu.setText(getString(R.string.stat_trong_thang));
        binding.statBoQua.txtGiaTri.setText(String.valueOf(canHo.size() - soMoi - soDaCo));
        binding.statBoQua.txtPhu.setText(getString(R.string.stat_thieu_phi));
        boolean coTheGui = binding.progress.getVisibility() != View.VISIBLE && soMoi > 0;
        binding.btnChot.setEnabled(coTheGui);
        binding.btnDoiHan.setEnabled(coTheGui); // only invoices not sent yet take the new date
        // Nothing left to bill this month: hide the floating button instead of showing a greyed-out one.
        if (soMoi > 0) {
            binding.btnChot.show();
        } else {
            binding.btnChot.hide();
        }
    }

    private void hienKhoanPhi() {
        binding.chipsPhi.removeAllViews();
        if (khoanPhi.isEmpty()) {
            Chip chip = new Chip(requireContext());
            chip.setText(R.string.chua_co_phi_chot);
            chip.setClickable(false);
            binding.chipsPhi.addView(chip);
            return;
        }
        if (phiTheoId(phiLoc) == null) {
            phiLoc = 0;
        }
        themChipPhi(0, getString(R.string.tat_ca));
        for (KhoanPhi phi : khoanPhi) {
            String text = Ui.cham(phi.tenToaNha, phi.ten + " " + Ui.tien(phi.donGia) + phi.donVi());
            themChipPhi(phi.id, KhoanPhi.TUAN.equals(phi.chuKy)
                    ? getString(R.string.phi_x_tuan, text, TinhPhi.soTuan(thang)) : text);
        }
    }

    private void themChipPhi(int phiId, String text) {
        Chip chip = (Chip) getLayoutInflater().inflate(R.layout.chip_loc, binding.chipsPhi, false);
        chip.setId(View.generateViewId());
        chip.setTag(phiId);
        chip.setText(text);
        chip.setChecked(phiId == phiLoc);
        binding.chipsPhi.addView(chip);
    }

    private KhoanPhi phiTheoId(int id) {
        for (KhoanPhi phi : khoanPhi) {
            if (phi.id == id) {
                return phi;
            }
        }
        return null;
    }

    /** List only the building of the picked fee; the totals and the issue button still cover the whole month. */
    private void apLoc() {
        KhoanPhi phi = phiTheoId(phiLoc);
        List<CanHo> loc = new ArrayList<>();
        for (CanHo item : canHo) {
            if (phi == null || item.toaNhaId == phi.toaNhaId) {
                loc.add(item);
            }
        }
        adapter.setData(loc, khoanPhi, soLuong, daPhatHanh, thang);
        binding.txtDanhSach.setText(phi == null ? getString(R.string.danh_sach_can_ho)
                : getString(R.string.danh_sach_can_ho_loc, phi.tenToaNha, loc.size(), canHo.size()));
    }

    /** Apartments the backend will actually invoice: no invoice yet this month and the building has fees. */
    private boolean sePhatHanh(CanHo item) {
        return !daPhatHanh.containsKey(item.id) && TinhPhi.coKhoanPhi(khoanPhi, item, soLuong);
    }

    private int soSePhatHanh() {
        int count = 0;
        for (CanHo item : canHo) {
            if (sePhatHanh(item)) {
                count++;
            }
        }
        return count;
    }

    private int soDaPhatHanh() {
        int count = 0;
        for (CanHo item : canHo) {
            if (daPhatHanh.containsKey(item.id)) {
                count++;
            }
        }
        return count;
    }

    private BigDecimal tongSePhatHanh() {
        BigDecimal tong = BigDecimal.ZERO;
        for (CanHo item : canHo) {
            if (sePhatHanh(item)) {
                tong = tong.add(TinhPhi.tongTien(khoanPhi, item, soLuong, thang));
            }
        }
        return tong;
    }

    private void dangTai(boolean loading) {
        // INVISIBLE, not GONE: the bar keeps its space so the form does not jump while loading.
        binding.progress.setVisibility(loading ? View.VISIBLE : View.INVISIBLE);
        if (loading) {
            binding.btnChot.setEnabled(false);
            binding.btnDoiHan.setEnabled(false);
        }
    }

    private void hienTrangThai(String message) {
        binding.txtTrangThai.setText(message);
        binding.txtTrangThai.setVisibility(message == null ? View.GONE : View.VISIBLE);
    }

    private void thongBao(String message) {
        Snackbar.make(binding.getRoot(), message, Snackbar.LENGTH_LONG).setAnchorView(binding.btnChot).show();
    }

    private static Calendar batDauThangUtc(String yyyyMm) {
        Calendar calendar = Calendar.getInstance(UTC);
        calendar.setTimeInMillis(parseUtc(yyyyMm + "-01"));
        return calendar;
    }

    private static long parseUtc(String yyyyMmDd) {
        try {
            return format("yyyy-MM-dd").parse(yyyyMmDd).getTime();
        } catch (ParseException e) {
            throw new IllegalArgumentException(yyyyMmDd, e);
        }
    }

    private static SimpleDateFormat format(String pattern) {
        SimpleDateFormat format = new SimpleDateFormat(pattern, Locale.US);
        format.setTimeZone(UTC);
        return format;
    }

    @Override
    public void onDestroyView() {
        super.onDestroyView();
        binding = null;
    }
}
