package vn.trusmebro.aoms.admin.ui;

import android.content.res.ColorStateList;
import android.content.res.Configuration;
import android.os.Bundle;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.GridLayout;
import android.widget.ImageView;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.core.content.ContextCompat;
import androidx.core.graphics.ColorUtils;
import androidx.fragment.app.Fragment;

import java.math.BigDecimal;
import java.util.List;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.billing.BaoCao;
import vn.trusmebro.aoms.admin.billing.CongNo;
import vn.trusmebro.aoms.admin.data.ApartmentRepository;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.BillingRepository;
import vn.trusmebro.aoms.admin.data.ContractRepository;
import vn.trusmebro.aoms.admin.data.IncidentRepository;
import vn.trusmebro.aoms.admin.data.ServiceRepository;
import vn.trusmebro.aoms.admin.data.Session;
import vn.trusmebro.aoms.admin.databinding.FragmentHomeBinding;
import vn.trusmebro.aoms.admin.databinding.ItemFeatureBinding;
import vn.trusmebro.aoms.admin.databinding.ItemMenuBinding;
import vn.trusmebro.aoms.admin.databinding.ViewTienDoBinding;
import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.DangKy;
import vn.trusmebro.aoms.admin.model.HoaDon;
import vn.trusmebro.aoms.admin.model.HopDong;
import vn.trusmebro.aoms.admin.model.SuCo;

/**
 * Manager home in the style of a wallet app: greeting header, a summary card of what needs attention,
 * a colourful grid of every screen, and a to-do list built from the same numbers.
 */
public class HomeFragment extends Fragment {
    private FragmentHomeBinding binding;

    /** Counts shown on the summary card and the to-do list. */
    private static final class TongQuan {
        int choDuyet;
        int suCoMoi;
        int canHoNo;
        int noTrenNguong;
        BigDecimal tongNo = BigDecimal.ZERO;
        int soCanHo;
        int soCanTrong;
        BigDecimal daThu = BigDecimal.ZERO;
        BigDecimal phaiThu = BigDecimal.ZERO;
        int hopDongSapHet;
        int thangMayCho;
        int dichVuCho;
    }

    @Override
    public View onCreateView(@NonNull LayoutInflater inflater, @Nullable ViewGroup container, @Nullable Bundle state) {
        binding = FragmentHomeBinding.inflate(inflater, container, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle state) {
        String hoTen = new Session(requireContext()).hoTen();
        binding.txtTen.setText(hoTen);
        binding.txtAvatar.setText(chuCaiDau(hoTen));
        binding.txtVaiTro.setText(R.string.ban_quan_ly);

        binding.btnThongBao.setOnClickListener(v -> mo(HostActivity.THONG_BAO));
        binding.oChoDuyet.setOnClickListener(v -> mo(HostActivity.THU_PHI));
        binding.oCongNo.setOnClickListener(v -> mo(HostActivity.CONG_NO));
        binding.oSuCo.setOnClickListener(v -> tab(R.id.nav_su_co));
        thanhTienDo(binding.oLapDay, R.drawable.ic_apartment, R.color.feature_blue, getString(R.string.ty_le_lap_day));
        binding.oLapDay.getRoot().setOnClickListener(v -> tab(R.id.nav_can_ho));
        thanhTienDo(binding.oDaThu, R.drawable.ic_payments, R.color.feature_teal,
                getString(R.string.da_thu_thang_x, Ui.thang(Ui.thangGanDay(1)[0])));
        binding.oDaThu.getRoot().setOnClickListener(v -> mo(HostActivity.BAO_CAO));

        veLuoi();
        binding.swipe.setOnRefreshListener(this::tai);
    }

    @Override
    public void onConfigurationChanged(@NonNull Configuration newConfig) {
        super.onConfigurationChanged(newConfig);
        if (binding != null) {
            veLuoi();
        }
    }

    /** Built again when turned: GridLayout refuses a smaller column count while it still holds the tiles. */
    private void veLuoi() {
        binding.luoi.removeAllViews();
        int cot = getResources().getConfiguration().screenWidthDp >= 600 ? 8 : 4;
        binding.luoi.setColumnCount(cot);
        chucNang(R.drawable.ic_apartment, R.color.feature_blue, R.string.tab_can_ho, v -> tab(R.id.nav_can_ho));
        chucNang(R.drawable.ic_receipt, R.color.feature_teal, R.string.tab_hoa_don, v -> tab(R.id.nav_hoa_don));
        chucNang(R.drawable.ic_payments, R.color.feature_pink, R.string.tab_thu_phi, v -> mo(HostActivity.THU_PHI));
        chucNang(R.drawable.ic_fee, R.color.feature_orange, R.string.tab_khoan_phi, v -> mo(HostActivity.KHOAN_PHI));
        chucNang(R.drawable.ic_build, R.color.feature_red, R.string.tab_su_co, v -> tab(R.id.nav_su_co));
        chucNang(R.drawable.ic_calendar, R.color.feature_green, R.string.tab_tien_ich, v -> mo(HostActivity.DICH_VU));
        chucNang(R.drawable.ic_notification, R.color.feature_purple, R.string.thong_bao, v -> mo(HostActivity.THONG_BAO));
        chucNang(R.drawable.ic_chart, R.color.feature_indigo, R.string.tab_bao_cao, v -> mo(HostActivity.BAO_CAO));
    }

    /** Numbers change while the manager works in other screens, so refresh whenever home is shown. */
    @Override
    public void onResume() {
        super.onResume();
        tai();
    }

    /** "Quản lý mẫu" → "M": Vietnamese given names come last. */
    static String chuCaiDau(String hoTen) {
        String[] tu = hoTen == null ? new String[0] : hoTen.trim().split("\\s+");
        String ten = tu.length == 0 ? "" : tu[tu.length - 1];
        return ten.isEmpty() ? "?" : ten.substring(0, 1).toUpperCase(java.util.Locale.forLanguageTag("vi-VN"));
    }

    private void chucNang(int icon, int mau, int ten, View.OnClickListener click) {
        ItemFeatureBinding item = ItemFeatureBinding.inflate(getLayoutInflater(), binding.luoi, false);
        int color = ContextCompat.getColor(requireContext(), mau);
        item.icon.setImageResource(icon);
        item.icon.setImageTintList(ColorStateList.valueOf(color));
        item.khungIcon.setBackgroundTintList(ColorStateList.valueOf(ColorUtils.setAlphaComponent(color, 0x24)));
        item.txtTen.setText(ten);
        item.getRoot().setOnClickListener(click);
        GridLayout.LayoutParams params = new GridLayout.LayoutParams(
                GridLayout.spec(GridLayout.UNDEFINED), GridLayout.spec(GridLayout.UNDEFINED, 1f));
        params.width = 0;
        binding.luoi.addView(item.getRoot(), params);
    }

    /** Same look as the grid: the icon in its colour on a faint wash of it. */
    private void toMau(ImageView view, int icon, int mau) {
        int color = ContextCompat.getColor(requireContext(), mau);
        view.setImageResource(icon);
        view.setImageTintList(ColorStateList.valueOf(color));
        view.setBackgroundTintList(ColorStateList.valueOf(ColorUtils.setAlphaComponent(color, 0x24)));
    }

    private void thanhTienDo(ViewTienDoBinding o, int icon, int mau, String nhan) {
        int color = ContextCompat.getColor(requireContext(), mau);
        toMau(o.icon, icon, mau);
        o.txtNhan.setText(nhan);
        o.thanh.setIndicatorColor(color);
        o.thanh.setTrackColor(ColorUtils.setAlphaComponent(color, 0x33));
    }

    private void mo(String manHinh) {
        startActivity(HostActivity.intent(requireContext(), manHinh));
    }

    private void tab(int id) {
        ((MainActivity) requireActivity()).chonTab(id);
    }

    private void tai() {
        binding.swipe.setRefreshing(true);
        BillingRepository billing = new BillingRepository(requireContext());
        IncidentRepository incidents = new IncidentRepository(requireContext());
        ServiceRepository services = new ServiceRepository(requireContext());
        ApartmentRepository apartments = new ApartmentRepository(requireContext());
        ContractRepository contracts = new ContractRepository(requireContext());
        Async.run(() -> {
            TongQuan tq = new TongQuan();
            tq.choDuyet = billing.thanhToanChoDuyet().size();
            tq.suCoMoi = incidents.danhSach(SuCo.MOI).size();
            for (CongNo.CanHoNo no : CongNo.theoCanHo(billing.congNo())) {
                tq.canHoNo++;
                tq.noTrenNguong += no.noTrenNguong() ? 1 : 0;
                tq.tongNo = tq.tongNo.add(no.tong);
            }
            List<CanHo> canHo = apartments.danhSach();
            tq.soCanHo = canHo.size();
            tq.soCanTrong = CanHo.soTrong(canHo);
            for (HoaDon hd : billing.hoaDonCuaThang(Ui.thangGanDay(1)[0])) {
                tq.phaiThu = tq.phaiThu.add(hd.tongTien);
                tq.daThu = "DA_THANH_TOAN".equals(hd.trangThai) ? tq.daThu.add(hd.tongTien) : tq.daThu;
            }
            for (HopDong hd : contracts.tatCa()) {
                tq.hopDongSapHet += hd.sapHetHan(Ui.homNayIso()) ? 1 : 0;
            }
            tq.thangMayCho = choDuyet(services.dangKy(ServiceRepository.THANG_MAY));
            tq.dichVuCho = choDuyet(services.dangKy(ServiceRepository.DICH_VU));
            return tq;
        }, new Async.Callback<TongQuan>() {
            @Override
            public void onSuccess(TongQuan tq) {
                if (binding == null) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                binding.txtLoi.setVisibility(View.GONE);
                binding.txtChoDuyet.setText(String.valueOf(tq.choDuyet));
                binding.txtSuCo.setText(String.valueOf(tq.suCoMoi));
                binding.txtCongNo.setText(Ui.tien(tq.tongNo));
                tienDo(binding.oLapDay, tq.soCanHo > 0, CanHo.phanTramLapDay(tq.soCanTrong, tq.soCanHo),
                        tq.soCanHo == 0 ? getString(R.string.chua_co_can_ho)
                                : getString(R.string.lap_day_trang_chu, tq.soCanTrong, tq.soCanHo));
                tienDo(binding.oDaThu, tq.phaiThu.signum() > 0, BaoCao.phanTramThu(tq.daThu, tq.phaiThu),
                        tq.phaiThu.signum() == 0 ? getString(R.string.chua_co_hoa_don_thang)
                                : getString(R.string.da_thu_tren_tong, Ui.tien(tq.daThu), Ui.tien(tq.phaiThu)));
                hienViec(tq);
            }

            @Override
            public void onError(Exception error) {
                if (binding == null || Ui.hetPhien(requireActivity(), error)) {
                    return;
                }
                binding.swipe.setRefreshing(false);
                binding.txtChoDuyet.setText("—");
                binding.txtSuCo.setText("—");
                binding.txtCongNo.setText("—");
                tienDo(binding.oLapDay, false, 0, "");
                tienDo(binding.oDaThu, false, 0, "");
                binding.dsViec.removeAllViews();
                binding.txtLoi.setText(getString(R.string.keo_thu_lai, ApiException.thongBao(error)));
                binding.txtLoi.setVisibility(View.VISIBLE);
            }
        });
    }

    private void tienDo(ViewTienDoBinding o, boolean coSo, int phanTram, String phu) {
        o.txtPhanTram.setText(coSo ? getString(R.string.phan_tram, phanTram) : "—");
        o.thanh.setProgressCompat(coSo ? phanTram : 0, true);
        o.txtPhu.setText(phu);
    }

    private static int choDuyet(List<DangKy> rows) {
        int n = 0;
        for (DangKy row : rows) {
            n += "CHO_DUYET".equals(row.trangThai) ? 1 : 0;
        }
        return n;
    }

    private void hienViec(TongQuan tq) {
        binding.dsViec.removeAllViews();
        if (tq.choDuyet > 0) {
            viec(R.drawable.ic_payments, R.color.feature_pink, getString(R.string.viec_thanh_toan, tq.choDuyet),
                    getString(R.string.viec_thanh_toan_mo_ta), v -> mo(HostActivity.THU_PHI));
        }
        if (tq.suCoMoi > 0) {
            viec(R.drawable.ic_build, R.color.feature_red, getString(R.string.viec_su_co, tq.suCoMoi),
                    getString(R.string.viec_su_co_mo_ta), v -> tab(R.id.nav_su_co));
        }
        if (tq.thangMayCho + tq.dichVuCho > 0) {
            viec(R.drawable.ic_calendar, R.color.feature_green, getString(R.string.viec_dang_ky, tq.thangMayCho + tq.dichVuCho),
                    getString(R.string.viec_dang_ky_mo_ta, tq.thangMayCho, tq.dichVuCho), v -> mo(HostActivity.DICH_VU));
        }
        if (tq.noTrenNguong > 0) {
            viec(R.drawable.ic_receipt, R.color.feature_teal, getString(R.string.viec_no, tq.noTrenNguong, CongNo.NGUONG_THANG),
                    getString(R.string.viec_no_mo_ta, tq.canHoNo, Ui.tien(tq.tongNo)), v -> mo(HostActivity.CONG_NO));
        }
        if (tq.hopDongSapHet > 0) {
            viec(R.drawable.ic_schedule, R.color.feature_blue, getString(R.string.viec_hop_dong, tq.hopDongSapHet),
                    getString(R.string.viec_hop_dong_mo_ta, HopDong.SAP_HET_HAN_NGAY), v -> mo(HostActivity.HOP_DONG));
        }
        if (binding.dsViec.getChildCount() == 0) {
            viec(R.drawable.ic_check, R.color.feature_green, getString(R.string.khong_co_viec),
                    getString(R.string.khong_co_viec_mo_ta), null);
        }
    }

    private void viec(int icon, int mau, String tieuDe, String moTa, View.OnClickListener click) {
        ItemMenuBinding item = ItemMenuBinding.inflate(getLayoutInflater(), binding.dsViec, true);
        toMau(item.icon, icon, mau);
        item.txtTieuDe.setText(tieuDe);
        item.txtMoTa.setText(moTa);
        if (click == null) {
            item.getRoot().setClickable(false);
            item.getRoot().setFocusable(false);
        } else {
            item.getRoot().setOnClickListener(click);
        }
    }

    @Override
    public void onDestroyView() {
        super.onDestroyView();
        binding = null;
    }
}
