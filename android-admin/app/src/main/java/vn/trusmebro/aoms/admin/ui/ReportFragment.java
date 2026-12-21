package vn.trusmebro.aoms.admin.ui;

import android.graphics.Color;
import android.os.Bundle;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;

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
import vn.trusmebro.aoms.admin.model.SuCo;

/**
 * Revenue (6 months), this month's collection rate, incidents by status, registrations (from /api/bao-cao/*),
 * the most booked facilities (from /api/tien-ich) and the average incident handling time (from /api/su-co).
 */
public class ReportFragment extends Fragment {
    private FragmentReportBinding binding;

    @Override
    public View onCreateView(@NonNull LayoutInflater inflater, @Nullable ViewGroup container, @Nullable Bundle state) {
        binding = FragmentReportBinding.inflate(inflater, container, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle state) {
        binding.txtLoi.setOnClickListener(v -> taiDuLieu());
        taiDuLieu();
    }

    private void taiDuLieu() {
        binding.progress.setVisibility(View.VISIBLE);
        binding.txtLoi.setVisibility(View.GONE);
        ReportRepository repository = new ReportRepository(requireContext());
        Async.run(repository::tai,
                new Async.Callback<ReportRepository.DuLieu>() {
                    @Override
                    public void onSuccess(ReportRepository.DuLieu result) {
                        if (binding == null) {
                            return;
                        }
                        binding.progress.setVisibility(View.GONE);
                        hienChiSo(result);
                        veDoanhThu(binding.chartDoanhThu, result.doanhThu6Thang);
                        veCongNo(binding.chartCongNo, result.daThu, result.conNo);
                        veSuCo(binding.chartSuCo, result.suCo);
                        veDichVu(result.dichVu);
                        veTienIch(result.tienIch);
                    }

                    @Override
                    public void onError(Exception error) {
                        if (binding == null || Ui.hetPhien(requireActivity(), error)) {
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

        binding.statDoanhThu.txtNhan.setText(R.string.doanh_thu_thang_nay);
        binding.statDoanhThu.txtGiaTri.setText(Ui.tien(duLieu.daThu));
        binding.statDoanhThu.txtPhu.setText(getString(R.string.hoa_don_thang_x, Ui.thang(duLieu.thangNay)));

        binding.statTyLe.txtNhan.setText(R.string.ty_le_thu);
        binding.statTyLe.txtGiaTri.setText(tong.signum() == 0 ? "—"
                : Math.round(duLieu.daThu.doubleValue() * 100 / tong.doubleValue()) + "%");
        binding.statTyLe.txtPhu.setText(getString(R.string.stat_tren_tong));

        binding.statDaThu.txtNhan.setText(R.string.da_thu);
        binding.statDaThu.txtGiaTri.setText(Ui.tien(duLieu.daThu));
        binding.statDaThu.txtPhu.setText(getString(R.string.stat_thang_nay));

        binding.statConNo.txtNhan.setText(R.string.con_no);
        binding.statConNo.txtGiaTri.setText(Ui.tien(duLieu.conNo));
        binding.statConNo.txtGiaTri.setTextColor(ContextCompat.getColor(requireContext(), R.color.chart_debt));
        binding.statConNo.txtPhu.setText(getString(R.string.stat_chua_thanh_toan));

        BaoCao.ThoiGianXuLy xuLy = duLieu.thoiGianXuLy;
        binding.statXuLy.txtNhan.setText(R.string.xu_ly_su_co_tb);
        binding.statXuLy.txtGiaTri.setText(xuLy.soSuCo == 0 ? "—" : thoiGian(xuLy.trungBinhPhut));
        binding.statXuLy.txtPhu.setText(xuLy.soSuCo == 0 ? getString(R.string.chua_co_su_co_hoan_tat)
                : getString(R.string.xu_ly_tren_x_su_co, xuLy.soSuCo));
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
        float tyLeDaThu = tong == 0 ? 0 : daThu.floatValue() * 100f / tong;

        PieDataSet dataSet = new PieDataSet(Arrays.asList(
                new PieEntry(daThu.floatValue(), getString(R.string.da_thu)),
                new PieEntry(conNo.floatValue(), getString(R.string.con_no))), "");
        dataSet.setColors(ContextCompat.getColor(requireContext(), R.color.brand),
                ContextCompat.getColor(requireContext(), R.color.chart_debt));
        dataSet.setSliceSpace(2f);
        dataSet.setValueTextColor(Color.WHITE);
        dataSet.setValueTextSize(12f);
        PieData data = new PieData(dataSet);
        data.setValueFormatter(anSoKhong("%.0f%%"));

        chart.setUsePercentValues(true);
        chart.setDrawEntryLabels(false);
        chart.setHoleColor(Color.TRANSPARENT);
        chart.setCenterText(getString(R.string.phan_tram_da_thu, Math.round(tyLeDaThu)));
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
