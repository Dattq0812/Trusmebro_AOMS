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
import com.github.mikephil.charting.charts.PieChart;
import com.github.mikephil.charting.components.XAxis;
import com.github.mikephil.charting.data.BarData;
import com.github.mikephil.charting.data.BarDataSet;
import com.github.mikephil.charting.data.BarEntry;
import com.github.mikephil.charting.data.PieData;
import com.github.mikephil.charting.data.PieDataSet;
import com.github.mikephil.charting.data.PieEntry;
import com.github.mikephil.charting.formatter.IndexAxisValueFormatter;
import com.github.mikephil.charting.formatter.PercentFormatter;
import com.google.android.material.color.MaterialColors;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.ReportRepository;
import vn.trusmebro.aoms.admin.databinding.FragmentReportBinding;

public class ReportFragment extends Fragment {
    private FragmentReportBinding binding;
    private final ReportRepository repository = new ReportRepository();

    private static final class DuLieu {
        final List<ReportRepository.DoanhThuThang> doanhThu;
        final ReportRepository.CongNo congNo;

        DuLieu(List<ReportRepository.DoanhThuThang> doanhThu, ReportRepository.CongNo congNo) {
            this.doanhThu = doanhThu;
            this.congNo = congNo;
        }
    }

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
        Async.run(() -> new DuLieu(repository.doanhThu6Thang(), repository.congNoThangNay()),
                new Async.Callback<DuLieu>() {
                    @Override
                    public void onSuccess(DuLieu result) {
                        if (binding == null) {
                            return;
                        }
                        binding.progress.setVisibility(View.GONE);
                        hienChiSo(result);
                        veDoanhThu(binding.chartDoanhThu, result.doanhThu);
                        veCongNo(binding.chartCongNo, result.congNo);
                    }

                    @Override
                    public void onError(Exception error) {
                        if (binding == null || ((MainActivity) requireActivity()).hetPhien(error)) {
                            return;
                        }
                        binding.progress.setVisibility(View.GONE);
                        binding.txtLoi.setText(ApiException.thongBao(error) + "\nChạm để thử lại");
                        binding.txtLoi.setVisibility(View.VISIBLE);
                    }
                });
    }

    private void hienChiSo(DuLieu duLieu) {
        ReportRepository.DoanhThuThang thangNay = duLieu.doanhThu.get(duLieu.doanhThu.size() - 1);
        ReportRepository.CongNo congNo = duLieu.congNo;
        long tong = congNo.daThu + congNo.conNo;

        binding.statDoanhThu.txtNhan.setText(R.string.doanh_thu_thang_nay);
        binding.statDoanhThu.txtGiaTri.setText(Ui.tien(thangNay.soTien));
        binding.statDoanhThu.txtPhu.setText("Tháng " + thangNay.thang);

        binding.statTyLe.txtNhan.setText(R.string.ty_le_thu);
        binding.statTyLe.txtGiaTri.setText(tong == 0 ? "—" : Math.round(congNo.daThu * 100.0 / tong) + "%");
        binding.statTyLe.txtPhu.setText("trên tổng phải thu");

        binding.statDaThu.txtNhan.setText(R.string.da_thu);
        binding.statDaThu.txtGiaTri.setText(Ui.tien(congNo.daThu));
        binding.statDaThu.txtPhu.setText("tháng này");

        binding.statConNo.txtNhan.setText(R.string.con_no);
        binding.statConNo.txtGiaTri.setText(Ui.tien(congNo.conNo));
        binding.statConNo.txtGiaTri.setTextColor(ContextCompat.getColor(requireContext(), R.color.chart_debt));
        binding.statConNo.txtPhu.setText("chưa thanh toán");
    }

    private void veDoanhThu(BarChart chart, List<ReportRepository.DoanhThuThang> doanhThu) {
        int textColor = mauChu();
        List<BarEntry> entries = new ArrayList<>();
        List<String> labels = new ArrayList<>();
        for (int i = 0; i < doanhThu.size(); i++) {
            entries.add(new BarEntry(i, doanhThu.get(i).soTien / 1_000_000f));
            labels.add(doanhThu.get(i).thang);
        }
        BarDataSet dataSet = new BarDataSet(entries, getString(R.string.doanh_thu_6_thang));
        dataSet.setColor(ContextCompat.getColor(requireContext(), R.color.brand));
        dataSet.setValueTextColor(textColor);
        dataSet.setValueTextSize(11f);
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

    private void veCongNo(PieChart chart, ReportRepository.CongNo congNo) {
        int textColor = mauChu();
        long tong = congNo.daThu + congNo.conNo;
        float tyLeDaThu = tong == 0 ? 0 : congNo.daThu * 100f / tong;

        PieDataSet dataSet = new PieDataSet(Arrays.asList(
                new PieEntry(congNo.daThu, "Đã thu"),
                new PieEntry(congNo.conNo, "Còn nợ")), "");
        dataSet.setColors(ContextCompat.getColor(requireContext(), R.color.brand),
                ContextCompat.getColor(requireContext(), R.color.chart_debt));
        dataSet.setSliceSpace(2f);
        dataSet.setValueTextColor(Color.WHITE);
        dataSet.setValueTextSize(12f);
        PieData data = new PieData(dataSet);
        data.setValueFormatter(new PercentFormatter(chart));

        chart.setUsePercentValues(true);
        chart.setDrawEntryLabels(false);
        chart.setHoleColor(Color.TRANSPARENT);
        chart.setCenterText(String.format(java.util.Locale.US, "%.0f%%\nđã thu", tyLeDaThu));
        chart.setCenterTextColor(textColor);
        chart.setCenterTextSize(16f);
        chart.getDescription().setEnabled(false);
        chart.getLegend().setTextColor(textColor);
        chart.setContentDescription("Đã thu " + Ui.tien(congNo.daThu) + ", còn nợ " + Ui.tien(congNo.conNo));
        chart.setData(data);
        chart.animateY(600);
        chart.invalidate();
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
