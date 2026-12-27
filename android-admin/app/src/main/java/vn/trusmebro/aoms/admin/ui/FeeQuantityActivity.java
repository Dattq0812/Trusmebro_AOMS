package vn.trusmebro.aoms.admin.ui;

import android.annotation.SuppressLint;
import android.content.Context;
import android.content.Intent;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextWatcher;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;

import androidx.activity.EdgeToEdge;
import androidx.activity.OnBackPressedCallback;
import androidx.annotation.NonNull;
import androidx.appcompat.app.AppCompatActivity;
import androidx.recyclerview.widget.GridLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.dialog.MaterialAlertDialogBuilder;
import com.google.android.material.snackbar.Snackbar;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.billing.KiemTra;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.BillingRepository;
import vn.trusmebro.aoms.admin.databinding.ActivityFeeQuantityBinding;
import vn.trusmebro.aoms.admin.databinding.ItemFeeQuantityBinding;
import vn.trusmebro.aoms.admin.model.KhoanPhi;
import vn.trusmebro.aoms.admin.model.SoLuongPhi;

/** Enter this month's quantity (m³ of water, number of bikes...) of one THEO_SO_LUONG fee, apartment by apartment. */
public class FeeQuantityActivity extends AppCompatActivity {
    private static final String EXTRA_ID = "id";
    private static final String EXTRA_TEN = "ten";
    private static final String EXTRA_MO_TA = "moTa";

    private ActivityFeeQuantityBinding binding;
    private BillingRepository billing;
    private int khoanPhiId;
    private String thang; // yyyy-MM
    private List<SoLuongPhi> rows = new ArrayList<>();
    /** Text typed but not saved yet, by apartment id. */
    private HashMap<Integer, String> dangSua = new HashMap<>();
    private final Adapter adapter = new Adapter();
    private final OnBackPressedCallback hoiKhiThoat = new OnBackPressedCallback(false) {
        @Override
        public void handleOnBackPressed() {
            hoiBoThayDoi(() -> finish(), null);
        }
    };

    static Intent intent(Context context, KhoanPhi phi) {
        return new Intent(context, FeeQuantityActivity.class)
                .putExtra(EXTRA_ID, phi.id)
                .putExtra(EXTRA_TEN, phi.ten)
                .putExtra(EXTRA_MO_TA, Ui.cham(phi.tenToaNha, Ui.tien(phi.donGia).concat(phi.donVi())));
    }

    @Override
    @SuppressWarnings({"unchecked", "deprecation"}) // the typed getSerializable needs API 33
    protected void onCreate(Bundle state) {
        EdgeToEdge.enable(this);
        super.onCreate(state);
        binding = ActivityFeeQuantityBinding.inflate(getLayoutInflater());
        setContentView(binding.getRoot());
        Ui.padSystemBars(binding.getRoot());
        billing = new BillingRepository(this);
        khoanPhiId = getIntent().getIntExtra(EXTRA_ID, 0);
        binding.toolbar.setTitle(getIntent().getStringExtra(EXTRA_TEN));
        binding.toolbar.setSubtitle(getIntent().getStringExtra(EXTRA_MO_TA));
        binding.toolbar.setNavigationOnClickListener(v -> getOnBackPressedDispatcher().onBackPressed());
        getOnBackPressedDispatcher().addCallback(this, hoiKhiThoat);

        String[] months = Ui.thangGanDay(6);
        String[] nhan = new String[months.length];
        for (int i = 0; i < months.length; i++) {
            nhan[i] = Ui.thang(months[i]);
        }
        thang = state == null ? months[0] : state.getString("thang", months[0]);
        if (state != null && state.getSerializable("dangSua") != null) {
            dangSua = (HashMap<Integer, String>) state.getSerializable("dangSua");
        }
        Ui.danhSachChon(binding.edtThang, nhan);
        binding.edtThang.setText(Ui.thang(thang), false);
        binding.edtThang.setOnItemClickListener((p, v, viTri, id) -> {
            if (months[viTri].equals(thang)) {
                return;
            }
            hoiBoThayDoi(() -> {
                thang = months[viTri];
                tai();
            }, () -> binding.edtThang.setText(Ui.thang(thang), false));
        });
        binding.recycler.setLayoutManager(new GridLayoutManager(this, Ui.soCot(binding.getRoot())));
        binding.recycler.setAdapter(adapter);
        binding.btnLuu.setOnClickListener(v -> luu());
        binding.txtTrangThai.setOnClickListener(v -> tai());
        capNhatNut();
        tai();
    }

    @Override
    protected void onSaveInstanceState(@NonNull Bundle outState) {
        super.onSaveInstanceState(outState);
        outState.putString("thang", thang);
        outState.putSerializable("dangSua", dangSua);
    }

    /** Runs {@code tiep} at once when nothing is typed, otherwise only after the user agrees to drop it. */
    private void hoiBoThayDoi(Runnable tiep, Runnable huy) {
        if (dangSua.isEmpty()) {
            tiep.run();
            return;
        }
        new MaterialAlertDialogBuilder(this)
                .setTitle(R.string.bo_so_luong_hoi)
                .setMessage(getString(R.string.bo_so_luong_mo_ta, dangSua.size(), Ui.thang(thang)))
                .setNegativeButton(R.string.o_lai, (d, w) -> d.cancel())
                .setPositiveButton(R.string.bo_thay_doi, (d, w) -> {
                    dangSua.clear();
                    capNhatNut();
                    tiep.run();
                })
                .setOnCancelListener(d -> {
                    if (huy != null) {
                        huy.run();
                    }
                })
                .show();
    }

    private void tai() {
        String thangTai = thang;
        dangTai(true);
        hienTrangThai(null);
        Async.run(() -> billing.soLuong(khoanPhiId, thangTai), new Async.Callback<List<SoLuongPhi>>() {
            @Override
            public void onSuccess(List<SoLuongPhi> result) {
                if (!thangTai.equals(thang)) {
                    return; // the user has picked another month meanwhile
                }
                dangTai(false);
                hien(result);
            }

            @Override
            public void onError(Exception error) {
                if (!thangTai.equals(thang) || Ui.hetPhien(FeeQuantityActivity.this, error)) {
                    return;
                }
                dangTai(false);
                hien(new ArrayList<>());
                hienTrangThai(error instanceof ApiException && ((ApiException) error).status == 404
                        ? getString(R.string.may_chu_chua_co_so_luong)
                        : getString(R.string.cham_thu_lai, ApiException.thongBao(error)));
            }
        });
    }

    private void hien(List<SoLuongPhi> result) {
        rows = result;
        adapter.taiLai();
        int chuaNhap = 0;
        for (SoLuongPhi row : rows) {
            chuaNhap += row.soLuong == null ? 1 : 0;
        }
        binding.txtTomTat.setText(rows.isEmpty() ? "" : chuaNhap == 0 ? getString(R.string.so_luong_du, rows.size())
                : getString(R.string.so_luong_con_thieu, chuaNhap, rows.size()));
        hienTrangThai(rows.isEmpty() ? getString(R.string.chua_co_can_ho) : null);
    }

    private void luu() {
        Map<Integer, BigDecimal> gui = new HashMap<>();
        for (int i = 0; i < rows.size(); i++) {
            String text = dangSua.get(rows.get(i).canHoId);
            if (text == null) {
                continue;
            }
            if (KiemTra.soLuongPhi(text) != null) {
                adapter.hienLoi();
                binding.recycler.scrollToPosition(i);
                return;
            }
            gui.put(rows.get(i).canHoId, new BigDecimal(text.trim()));
        }
        dangTai(true);
        Async.run(() -> billing.luuSoLuong(khoanPhiId, thang, gui), new Async.Callback<List<SoLuongPhi>>() {
            @Override
            public void onSuccess(List<SoLuongPhi> result) {
                dangTai(false);
                dangSua.clear();
                capNhatNut();
                hien(result);
                setResult(RESULT_OK);
                Snackbar.make(binding.getRoot(), getString(R.string.da_luu_so_luong, gui.size(), Ui.thang(thang)), Snackbar.LENGTH_LONG)
                        .setAnchorView(binding.btnLuu).show();
            }

            @Override
            public void onError(Exception error) {
                dangTai(false);
                if (!Ui.hetPhien(FeeQuantityActivity.this, error)) {
                    Snackbar.make(binding.getRoot(), ApiException.thongBao(error), Snackbar.LENGTH_LONG)
                            .setAnchorView(binding.btnLuu).show();
                }
            }
        });
    }

    private void capNhatNut() {
        binding.btnLuu.setEnabled(!dangSua.isEmpty());
        binding.btnLuu.setText(dangSua.isEmpty() ? getString(R.string.luu) : getString(R.string.luu_x_can, dangSua.size()));
        hoiKhiThoat.setEnabled(!dangSua.isEmpty());
    }

    /** The fields are locked while loading or saving so a value typed meanwhile is not lost. */
    private void dangTai(boolean loading) {
        binding.progress.setVisibility(loading ? View.VISIBLE : View.INVISIBLE);
        binding.layoutThang.setEnabled(!loading);
        adapter.khoa(loading);
        if (loading) {
            binding.btnLuu.setEnabled(false);
        } else {
            capNhatNut();
        }
    }

    private void hienTrangThai(String message) {
        binding.txtTrangThai.setText(message);
        binding.txtTrangThai.setVisibility(message == null ? View.GONE : View.VISIBLE);
    }

    private static String so(BigDecimal value) {
        return value == null ? "" : value.stripTrailingZeros().toPlainString();
    }

    @SuppressLint("NotifyDataSetChanged") // every row changes when a month is loaded or locked
    private final class Adapter extends RecyclerView.Adapter<Adapter.Holder> {
        private boolean khoa;
        private boolean hienLoi;

        void taiLai() {
            hienLoi = false;
            notifyDataSetChanged();
        }

        void khoa(boolean value) {
            khoa = value;
            notifyDataSetChanged();
        }

        void hienLoi() {
            hienLoi = true;
            notifyDataSetChanged();
        }

        @NonNull
        @Override
        public Holder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
            return new Holder(ItemFeeQuantityBinding.inflate(LayoutInflater.from(parent.getContext()), parent, false));
        }

        @Override
        public void onBindViewHolder(@NonNull Holder holder, int position) {
            SoLuongPhi row = rows.get(position);
            holder.row = null; // the text set below is not typed by the user
            String text = dangSua.get(row.canHoId);
            holder.b.txtCanHo.setText(row.maCanHo);
            holder.b.txtGhiChu.setText(Ui.dong(row.soLuong == null ? getString(R.string.chua_nhap)
                            : row.tuThang.equals(thang) ? getString(R.string.da_nhap)
                            : getString(R.string.dung_so_thang, Ui.thang(row.tuThang)),
                    row.daPhatHanh ? getString(R.string.da_bao_phi_khong_doi) : null));
            holder.b.txtGhiChu.setTextColor(getColor(row.soLuong != null && row.tuThang.equals(thang)
                    ? R.color.status_ok_fg : R.color.status_warn_fg));
            holder.b.edtSoLuong.setText(text == null ? so(row.soLuong) : text);
            holder.b.layoutSoLuong.setHint(getString(R.string.so_luong));
            holder.b.edtSoLuong.setContentDescription(getString(R.string.so_luong_cua_can, row.maCanHo));
            holder.b.layoutSoLuong.setError(hienLoi && text != null ? KiemTra.soLuongPhi(text) : null);
            holder.b.layoutSoLuong.setEnabled(!khoa);
            holder.row = row;
        }

        @Override
        public int getItemCount() {
            return rows.size();
        }

        final class Holder extends RecyclerView.ViewHolder {
            final ItemFeeQuantityBinding b;
            SoLuongPhi row;

            Holder(ItemFeeQuantityBinding b) {
                super(b.getRoot());
                this.b = b;
                b.edtSoLuong.addTextChangedListener(new TextWatcher() {
                    @Override
                    public void beforeTextChanged(CharSequence s, int start, int count, int after) {
                    }

                    @Override
                    public void onTextChanged(CharSequence s, int start, int before, int count) {
                    }

                    @Override
                    public void afterTextChanged(Editable s) {
                        if (row == null) {
                            return;
                        }
                        String text = s.toString();
                        // Retyping the number already saved for this month is not a change.
                        if (text.equals(so(row.soLuong)) && (row.soLuong == null || row.tuThang.equals(thang))) {
                            dangSua.remove(row.canHoId);
                        } else {
                            dangSua.put(row.canHoId, text);
                        }
                        b.layoutSoLuong.setError(null);
                        capNhatNut();
                    }
                });
            }
        }
    }
}
