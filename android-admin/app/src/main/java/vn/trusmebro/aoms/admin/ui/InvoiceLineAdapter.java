package vn.trusmebro.aoms.admin.ui;

import android.annotation.SuppressLint;
import android.content.Context;
import android.content.res.ColorStateList;
import android.text.TextUtils;
import android.view.LayoutInflater;
import android.view.ViewGroup;

import androidx.annotation.NonNull;
import androidx.core.content.ContextCompat;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.color.MaterialColors;

import java.math.BigDecimal;
import java.util.Collections;
import java.util.List;
import java.util.Map;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.billing.TinhPhi;
import vn.trusmebro.aoms.admin.databinding.ItemInvoiceLineBinding;
import vn.trusmebro.aoms.admin.model.CanHo;
import vn.trusmebro.aoms.admin.model.KhoanPhi;

/** One row per apartment: already issued (real total), skipped (no fee), or the total it will get. */
final class InvoiceLineAdapter extends RecyclerView.Adapter<InvoiceLineAdapter.Holder> {
    private List<CanHo> canHo = Collections.emptyList();
    private List<KhoanPhi> khoanPhi = Collections.emptyList();
    private Map<Integer, Map<Integer, BigDecimal>> soLuong = Collections.emptyMap();
    private Map<Integer, BigDecimal> daPhatHanh = Collections.emptyMap();
    private String thang;

    @SuppressLint("NotifyDataSetChanged") // the whole preview changes at once
    void setData(List<CanHo> canHo, List<KhoanPhi> khoanPhi, Map<Integer, Map<Integer, BigDecimal>> soLuong,
                 Map<Integer, BigDecimal> daPhatHanh, String thang) {
        this.soLuong = soLuong;
        this.canHo = canHo;
        this.khoanPhi = khoanPhi;
        this.daPhatHanh = daPhatHanh;
        this.thang = thang;
        notifyDataSetChanged();
    }

    @NonNull
    @Override
    public Holder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        return new Holder(ItemInvoiceLineBinding.inflate(LayoutInflater.from(parent.getContext()), parent, false));
    }

    @Override
    public void onBindViewHolder(@NonNull Holder holder, int position) {
        CanHo item = canHo.get(position);
        ItemInvoiceLineBinding b = holder.binding;
        Context context = b.getRoot().getContext();
        b.txtCanHo.setText(item.maCanHo);
        BigDecimal daCo = daPhatHanh.get(item.id);
        List<String> chuaNhap = TinhPhi.chuaNhap(khoanPhi, item, soLuong);
        String thieu = chuaNhap.isEmpty() ? null : context.getString(R.string.chua_nhap_x, TextUtils.join(", ", chuaNhap));
        if (daCo != null) {
            b.txtChiTiet.setText(context.getString(R.string.toa_dien_tich, item.tenToaNha, Ui.so(item.dienTich)));
            b.txtTongTien.setText(Ui.tien(daCo));
            trangThai(b, R.string.da_phat_hanh, R.color.status_ok_bg, R.color.status_ok_fg);
        } else if (!TinhPhi.coKhoanPhi(khoanPhi, item, soLuong)) {
            b.txtChiTiet.setText(chuaNhap.isEmpty() ? context.getString(R.string.toa_chua_co_phi, item.tenToaNha)
                    : Ui.dong(item.tenToaNha, thieu));
            b.txtTongTien.setText("—");
            trangThai(b, R.string.bo_qua, R.color.status_muted_bg, R.color.status_muted_fg);
        } else {
            b.txtChiTiet.setText(Ui.dong(context.getString(R.string.toa_dien_tich, item.tenToaNha, Ui.so(item.dienTich)), thieu));
            b.txtTongTien.setText(Ui.tien(TinhPhi.tongTien(khoanPhi, item, soLuong, thang)));
            b.txtTrangThaiDong.setText(R.string.se_phat_hanh);
            b.txtTrangThaiDong.setBackgroundTintList(ColorStateList.valueOf(
                    MaterialColors.getColor(b.getRoot(), com.google.android.material.R.attr.colorPrimaryContainer)));
            b.txtTrangThaiDong.setTextColor(
                    MaterialColors.getColor(b.getRoot(), com.google.android.material.R.attr.colorOnPrimaryContainer));
        }
        b.getRoot().setContentDescription(context.getString(R.string.mo_ta_dong_hoa_don,
                item.maCanHo, b.txtChiTiet.getText(), b.txtTongTien.getText(), b.txtTrangThaiDong.getText()));
    }

    private static void trangThai(ItemInvoiceLineBinding b, int text, int bg, int fg) {
        Context context = b.getRoot().getContext();
        b.txtTrangThaiDong.setText(text);
        b.txtTrangThaiDong.setBackgroundTintList(ColorStateList.valueOf(ContextCompat.getColor(context, bg)));
        b.txtTrangThaiDong.setTextColor(ContextCompat.getColor(context, fg));
    }

    @Override
    public int getItemCount() {
        return canHo.size();
    }

    static final class Holder extends RecyclerView.ViewHolder {
        final ItemInvoiceLineBinding binding;

        Holder(ItemInvoiceLineBinding binding) {
            super(binding.getRoot());
            this.binding = binding;
        }
    }
}
