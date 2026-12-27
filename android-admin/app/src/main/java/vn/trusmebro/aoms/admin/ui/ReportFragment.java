package vn.trusmebro.aoms.admin.ui;

import android.content.Intent;
import android.graphics.Color;
import android.os.Bundle;
import android.text.TextUtils;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;

import androidx.activity.result.ActivityResultLauncher;
import androidx.activity.result.contract.ActivityResultContracts;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.core.content.ContextCompat;
import androidx.fragment.app.Fragment;

import com.github.mikephil.charting.charts.BarChart;
import com.github.mikephil.charting.charts.HorizontalBarChart;
import com.github.mikephil.charting.charts.PieChart;
import com.github.mikephil.charting.components.XAxis;
import com.github.mikephil.charting.data.BarData;
import com.github.mikephil.charting.data.BarDataSet;
import com.github.mikephil.charting.data.BarEntry;
import com.github.mikephil.charting.data.PieData;
import com.github.mikephil.charting.data.PieDataSet;
import com.github.mikephil.charting.data.PieEntry;
import com.github.mikephil.charting.formatter.IndexAxisValueFormatter;
import com.github.mikephil.charting.formatter.ValueFormatter;
import com.google.android.material.color.MaterialColors;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.billing.BaoCao;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.ReportRepository;
import vn.trusmebro.aoms.admin.databinding.FragmentReportBinding;
import vn.trusmebro.aoms.admin.databinding.ItemFeeLineBinding;
import vn.trusmebro.aoms.admin.databinding.ViewStatBinding;
import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.HoaDon;
import vn.trusmebro.aoms.admin.model.SuCo;

/**
 * The report of one chosen month: collection rate and who still owes, incidents by status, registrations
 * (from /api/bao-cao/*), revenue of the 6 months ending there,
 * the most booked facilities (from /api/tien-ich) and the average incident handling time (from /api/su-co).
 */
public class ReportFragment extends Fragment {
    private FragmentReportBinding binding;
    private String thang; // yyyy-MM
    /** Counts loads so a slow answer for the month picked before is dropped. */
    private int lanTai;
    /** The invoice may have been paid or changed on the detail screen, so reload when coming back. */
    private final ActivityResultLauncher<Intent> moHoaDon = registerForActivityResult(
            new ActivityResultContracts.StartActivityForResult(), result -> {
                if (binding != null) {
                    taiDuLieu();
                }
            });

    @Override
    public View onCreateView(@NonNull LayoutInflater inflater, @Nullable ViewGroup container, @Nullable Bundle state) {
        binding = FragmentReportBinding.inflate(inflater, container, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle state) {
        String[] thangChon = Ui.thangGanDay(12);
        String[] nhan = new String[thangChon.length];
        for (int i = 0; i < thangChon.length; i++) {
            nhan[i] = Ui.thang(thangChon[i]);
        }
        thang = state == null ? thangChon[0] : state.getString("thang", thangChon[0]);
        Ui.danhSachChon(binding.edtThang, nhan);
        binding.edtThang.setText(Ui.thang(thang), false);
        binding.edtThang.setOnItemClickListener((parent, v, position, id) -> {
            thang = thangChon[position];
            taiDuLieu();
        });
        binding.txtLoi.setOnClickListener(v -> taiDuLieu());
        taiDuLieu();
    }

    @Override
    public void onSaveInstanceState(@NonNull Bundle outState) {
        super.onSaveInstanceState(outState);
        outState.putString("thang", thang);
    }

    private void taiDuLieu() {
        binding.progress.setVisibility(View.VISIBLE);
        binding.txtLoi.setVisibility(View.GONE);
        ReportRepository repository = new ReportRepository(requireContext());
        int lan = ++lanTai;
        String thangTai = thang;
        Async.run(() -> repository.tai(thangTai),
                new Async.Callback<ReportRepository.DuLieu>() {
                    @Override
                    public void onSuccess(ReportRepository.DuLieu result) {
                        if (binding == null || lan != lanTai) {
                            return;
                        }
                        binding.progress.setVisibility(View.GONE);
                        hienChiSo(result);
                        hienConNo(result);
                        veDoanhThu(binding.chartDoanhThu, result.doanhThu6Thang);
                        veCongNo(binding.chartCongNo, result.daThu, result.conNo);
                        veSuCo(binding.chartSuCo, result.suCo);
                        veDichVu(result.dichVu);
                        veTienIch(result.tienIch);
                    }

                    @Override
                    public void onError(Exception error) {
                        if (binding == null || Ui.hetPhien(requireActivity(), error) || lan != lanTai) {
                            return;
                        }
                        binding.progress.setVisibility(View.GONE);
                        binding.txtLoi.setText(getString(R.string.cham_thu_lai, ApiException.thongBao(error)));
                        binding.txtLoi.setVisibility(View.VISIBLE);
                    }
                });
    }

    private void hienChiSo(ReportRepository.DuLieu duLieu) {
        BigDecimal tong = duLieu.daThu.add(duLieu.conNo);

        icon(binding.statDoanhThu, R.drawable.ic_chart);
        binding.statDoanhThu.txtNhan.setText(R.string.doanh_thu_trong_thang);
        binding.statDoanhThu.txtGiaTri.setText(Ui.tien(duLieu.daThu));
        binding.statDoanhThu.txtPhu.setText(getString(R.string.hoa_don_thang_x, Ui.thang(duLieu.thang)));

        icon(binding.statTyLe, R.drawable.ic_payments);
        binding.statTyLe.txtNhan.setText(R.string.ty_le_thu);
        binding.statTyLe.txtGiaTri.setText(tong.signum() == 0 ? "—"
                : getString(R.string.phan_tram, BaoCao.phanTramThu(duLieu.daThu, tong)));
        binding.statTyLe.txtPhu.setText(getString(R.string.stat_tren_tong));

        icon(binding.statDaThu, R.drawable.ic_receipt);
        binding.statDaThu.txtNhan.setText(R.string.da_thu);
        binding.statDaThu.txtGiaTri.setText(Ui.tien(duLieu.daThu));
        binding.statDaThu.txtPhu.setText(getString(R.string.so_hoa_don_da_thu,
                duLieu.soHoaDon - duLieu.chuaDong.size(), duLieu.soHoaDon));

        icon(binding.statConNo, R.drawable.ic_fee);
        binding.statConNo.txtNhan.setText(R.string.con_no);
        binding.statConNo.txtGiaTri.setText(Ui.tien(duLieu.conNo));
        binding.statConNo.txtGiaTri.setTextColor(ContextCompat.getColor(requireContext(), R.color.chart_debt));
        binding.statConNo.txtPhu.setText(getString(R.string.so_hoa_don_chua_dong, duLieu.chuaDong.size()));

        icon(binding.statLapDay, R.drawable.ic_apartment);
        binding.statLapDay.txtNhan.setText(R.string.ty_le_lap_day);
        binding.statLapDay.txtGiaTri.setText(duLieu.soCanHo == 0 ? "—"
                : getString(R.string.phan_tram, CanHo.phanTramLapDay(duLieu.soCanTrong, duLieu.soCanHo)));
        binding.statLapDay.txtPhu.setText(getString(R.string.co_nguoi_o_tren_tong,
                duLieu.soCanHo - duLieu.soCanTrong, duLieu.soCanHo));

        BaoCao.ThoiGianXuLy xuLy = duLieu.thoiGianXuLy;
        icon(binding.statXuLy, R.drawable.ic_build);
        binding.statXuLy.txtNhan.setText(R.string.xu_ly_su_co_tb);
        binding.statXuLy.txtGiaTri.setText(xuLy.soSuCo == 0 ? "—" : thoiGian(xuLy.trungBinhPhut));
        binding.statXuLy.txtPhu.setText(xuLy.soSuCo == 0 ? getString(R.string.chua_co_su_co_hoan_tat)
                : getString(R.string.xu_ly_tren_x_su_co, xuLy.soSuCo));
    }

    private static void icon(ViewStatBinding stat, int icon) {
        stat.icon.setImageResource(icon);
        stat.icon.setVisibility(View.VISIBLE);
    }

    /** Who has not paid the chosen month yet; a row opens the invoice. */
    private void hienConNo(ReportRepository.DuLieu duLieu) {
        binding.dsConNo.removeAllViews();
        binding.txtConNo.setText(duLieu.soHoaDon == 0 ? getString(R.string.chua_co_hoa_don_thang)
                : duLieu.chuaDong.isEmpty() ? getString(R.string.da_dong_du, duLieu.soHoaDon)
                : getString(R.string.con_no_ghi_chu));
        for (HoaDon hd : duLieu.chuaDong) {
            ItemFeeLineBinding dong = ItemFeeLineBinding.inflate(getLayoutInflater(), binding.dsConNo, true);
            List<String> ten = duLieu.nguoiO.get(hd.canHoId);
            dong.txtTen.setText(getString(R.string.can_x, hd.maCanHo));
            dong.txtCach.setText(Ui.cham(ten == null || ten.isEmpty() ? getString(R.string.can_ho_trong)
                    : TextUtils.join(", ", ten), "QUA_HAN".equals(hd.trangThai) ? getString(R.string.qua_han) : null));
            dong.txtThanhTien.setText(Ui.tien(hd.tongTien));
            dong.getRoot().setOnClickListener(v ->
                    moHoaDon.launch(InvoiceDetailActivity.intent(requireContext(), hd.id)));
        }
    }

    /** 3010 → "2 ngày 2 giờ", 150 → "2 giờ 30 phút", 45 → "45 phút". */
    private String thoiGian(long phut) {
        int ngay = (int) (phut / 1440);
        int gio = (int) (phut % 1440 / 60);
        if (ngay > 0) {
            return getString(R.string.thoi_gian_ngay_gio, ngay, gio);
        }
        return gio > 0 ? getString(R.string.thoi_gian_gio_phut, gio, (int) (phut % 60))
                : getString(R.string.thoi_gian_phut, (int) phut);
    }

    private void veDoanhThu(BarChart chart, Map<String, BigDecimal> doanhThu) {
        int textColor = mauChu();
        List<BarEntry> entries = new ArrayList<>();
        List<String> labels = new ArrayList<>();
        for (Map.Entry<String, BigDecimal> thang : doanhThu.entrySet()) {
            entries.add(new BarEntry(entries.size(), thang.getValue().floatValue() / 1_000_000f));
            labels.add(Ui.thang(thang.getKey()));
        }
        BarDataSet dataSet = new BarDataSet(entries, getString(R.string.doanh_thu_6_thang));
        dataSet.setColor(ContextCompat.getColor(requireContext(), R.color.brand));
        dataSet.setValueTextColor(textColor);
        dataSet.setValueTextSize(11f);
        dataSet.setValueFormatter(anSoKhong("%.2f"));
        BarData data = new BarData(dataSet);
        data.setBarWidth(0.6f);

        XAxis xAxis = chart.getXAxis();
        xAxis.setValueFormatter(new IndexAxisValueFormatter(labels));
        xAxis.setGranularity(1f);
        xAxis.setPosition(XAxis.XAxisPosition.BOTTOM);
        xAxis.setDrawGridLines(false);
        xAxis.setTextColor(textColor);
        chart.getAxisLeft().setAxisMinimum(0f);
        chart.getAxisLeft().setTextColor(textColor);
        chart.getAxisLeft().setGridColor(MaterialColors.getColor(chart,
                com.google.android.material.R.attr.colorOutlineVariant));
        chart.getAxisLeft().setDrawAxisLine(false);
        chart.setTouchEnabled(false); // read-only chart: avoid accidental zoom inside the scroll view
        chart.getAxisRight().setEnabled(false);
        chart.getDescription().setEnabled(false);
        chart.getLegend().setEnabled(false);
        chart.setContentDescription(getString(R.string.doanh_thu_6_thang));
        chart.setData(data);
        chart.setFitBars(true);
        chart.animateY(600);
        chart.invalidate();
    }

    private void veCongNo(PieChart chart, BigDecimal daThu, BigDecimal conNo) {
        int textColor = mauChu();
        float tong = daThu.floatValue() + conNo.floatValue();

        PieDataSet dataSet = new PieDataSet(Arrays.asList(
                new PieEntry(daThu.floatValue(), getString(R.string.da_thu)),
                new PieEntry(conNo.floatValue(), getString(R.string.con_no))), "");
        dataSet.setColors(ContextCompat.getColor(requireContext(), R.color.brand),
                ContextCompat.getColor(requireContext(), R.color.chart_debt));
        dataSet.setSliceSpace(2f);
        // The slices turn pale in dark mode, where white would be unreadable.
        dataSet.setValueTextColor(ContextCompat.getColor(requireContext(), R.color.m3_on_primary));
        dataSet.setValueTextSize(12f);
        PieData data = new PieData(dataSet);
        data.setValueFormatter(anSoKhong("%.0f%%"));

        chart.setUsePercentValues(true);
        chart.setDrawEntryLabels(false);
        chart.setHoleColor(Color.TRANSPARENT);
        chart.setCenterText(getString(R.string.phan_tram_da_thu, BaoCao.phanTramThu(daThu, daThu.add(conNo))));
        chart.setCenterTextColor(textColor);
        chart.setCenterTextSize(16f);
        chart.getDescription().setEnabled(false);
        chart.getLegend().setTextColor(textColor);
        chart.setContentDescription(getString(R.string.mo_ta_bieu_do_thu, Ui.tien(daThu), Ui.tien(conNo)));
        if (tong == 0) {
            chart.clear(); // an empty pie would draw nothing but "0%"; show the "no data" text instead
            chart.setNoDataText(getString(R.string.chua_co_hoa_don_thang));
            chart.setNoDataTextColor(textColor);
            return;
        }
        chart.setData(data);
        chart.animateY(600);
        chart.invalidate();
    }

    private void veSuCo(HorizontalBarChart chart, Map<String, Integer> suCo) {
        Map<String, Integer> nhan = new LinkedHashMap<>();
        for (Map.Entry<String, Integer> row : suCo.entrySet()) {
            nhan.put(SuCo.nhanTrangThai(row.getKey()), row.getValue());
        }
        veNgang(chart, nhan, getString(R.string.su_co_theo_trang_thai));
    }

    /** Total registrations per kind, plus a line saying how many still wait for approval. */
    private void veDichVu(Map<String, int[]> dichVu) {
        Map<String, Integer> tong = new LinkedHashMap<>();
        String[] nhan = getResources().getStringArray(R.array.loai_dang_ky);
        int thangMayCho = dichVu.get("THANG_MAY")[1];
        int dichVuCho = dichVu.get("DICH_VU")[1];
        for (int i = 0; i < BaoCao.LOAI_DICH_VU.length; i++) {
            tong.put(nhan[i], dichVu.get(BaoCao.LOAI_DICH_VU[i])[0]);
        }
        binding.txtDichVuCho.setText(getString(R.string.dang_cho_duyet_dv, thangMayCho, dichVuCho));
        veNgang(binding.chartDichVu, tong, getString(R.string.dang_ky_dich_vu_bao_cao));
    }

    /** Top facilities by booked places; the most booked one is also named in the line above the chart. */
    private void veTienIch(Map<String, Integer> tienIch) {
        if (tienIch.isEmpty()) {
            binding.txtTienIch.setText(R.string.tien_ich_chua_co_luot);
            binding.chartTienIch.setVisibility(View.GONE);
            return;
        }
        Map.Entry<String, Integer> dauBang = tienIch.entrySet().iterator().next();
        binding.txtTienIch.setText(getString(R.string.tien_ich_ghi_chu, dauBang.getKey(), dauBang.getValue()));
        binding.chartTienIch.setVisibility(View.VISIBLE);
        veNgang(binding.chartTienIch, tienIch, getString(R.string.tien_ich_dung_nhieu_nhat));
    }

    /** Horizontal bars, first map entry drawn on top; values are counts. */
    private void veNgang(HorizontalBarChart chart, Map<String, Integer> nhanSoLuong, String tieuDe) {
        int textColor = mauChu();
        List<BarEntry> entries = new ArrayList<>();
        List<String> labels = new ArrayList<>();
        StringBuilder moTa = new StringBuilder(tieuDe).append(':');
        // A horizontal bar chart draws index 0 at the bottom; add in reverse so the first entry is on top.
        List<Map.Entry<String, Integer>> rows = new ArrayList<>(nhanSoLuong.entrySet());
        java.util.Collections.reverse(rows);
        for (Map.Entry<String, Integer> row : rows) {
            entries.add(new BarEntry(entries.size(), row.getValue()));
            labels.add(row.getKey());
            moTa.append(' ').append(row.getKey()).append(' ').append(row.getValue()).append(',');
        }
        BarDataSet dataSet = new BarDataSet(entries, tieuDe);
        dataSet.setColor(ContextCompat.getColor(requireContext(), R.color.brand));
        dataSet.setValueTextColor(textColor);
        dataSet.setValueTextSize(11f);
        dataSet.setValueFormatter(anSoKhong("%.0f"));
        BarData data = new BarData(dataSet);
        data.setBarWidth(0.6f);

        XAxis xAxis = chart.getXAxis();
        xAxis.setValueFormatter(new IndexAxisValueFormatter(labels));
        xAxis.setGranularity(1f);
        xAxis.setLabelCount(labels.size());
        xAxis.setPosition(XAxis.XAxisPosition.BOTTOM);
        xAxis.setDrawGridLines(false);
        xAxis.setTextColor(textColor);
        chart.getAxisLeft().setAxisMinimum(0f);
        chart.getAxisLeft().setGranularity(1f);
        chart.getAxisLeft().setEnabled(false);
        chart.getAxisRight().setEnabled(false);
        chart.setTouchEnabled(false);
        chart.getDescription().setEnabled(false);
        chart.getLegend().setEnabled(false);
        chart.setContentDescription(moTa);
        chart.setData(data);
        chart.setFitBars(true);
        chart.animateY(600);
        chart.invalidate();
    }

    /** Value labels in {@code format}, but none on empty bars/slices (a row of "0.00" is just noise). */
    private static ValueFormatter anSoKhong(String format) {
        return new ValueFormatter() {
            @Override
            public String getFormattedValue(float value) {
                return value < 0.005f ? "" : String.format(java.util.Locale.US, format, value);
            }
        };
    }

    /** MPAndroidChart draws black text by default; follow the theme so dark mode stays readable. */
    private int mauChu() {
        return MaterialColors.getColor(binding.getRoot(), com.google.android.material.R.attr.colorOnSurface);
    }

    @Override
    public void onDestroyView() {
        super.onDestroyView();
        binding = null;
    }
}
