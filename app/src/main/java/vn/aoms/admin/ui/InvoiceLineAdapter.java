package vn.aoms.admin.ui;

import android.annotation.SuppressLint;
import android.view.LayoutInflater;
import android.view.ViewGroup;

import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;

import java.math.BigDecimal;
import java.util.Collections;
import java.util.List;
import java.util.Map;

import vn.aoms.admin.billing.TinhPhi;
import vn.aoms.admin.databinding.ItemInvoiceLineBinding;
import vn.aoms.admin.model.CanHo;
import vn.aoms.admin.model.KhoanPhi;

/** One row per apartment: already issued (real total), skipped (no fee), or the total it will get. */
final class InvoiceLineAdapter extends RecyclerView.Adapter<InvoiceLineAdapter.Holder> {
    private List<CanHo> canHo = Collections.emptyList();
    private List<KhoanPhi> khoanPhi = Collections.emptyList();
    private Map<Integer, BigDecimal> daPhatHanh = Collections.emptyMap();

    @SuppressLint("NotifyDataSetChanged") // the whole preview changes at once
    void setData(List<CanHo> canHo, List<KhoanPhi> khoanPhi, Map<Integer, BigDecimal> daPhatHanh) {
        this.canHo = canHo;
        this.khoanPhi = khoanPhi;
        this.daPhatHanh = daPhatHanh;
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
        String dienTich = Ui.so(item.dienTich) + " m²";
        holder.binding.txtCanHo.setText(item.maCanHo + " · " + item.tenToaNha);
        BigDecimal daCo = daPhatHanh.get(item.id);
        if (daCo != null) {
            holder.binding.txtChiTiet.setText(dienTich + " · Đã phát hành");
            holder.binding.txtTongTien.setText(Ui.tien(daCo));
        } else if (!TinhPhi.coKhoanPhi(khoanPhi, item)) {
            holder.binding.txtChiTiet.setText(dienTich + " · Tòa chưa có khoản phí, sẽ bỏ qua");
            holder.binding.txtTongTien.setText("—");
        } else {
            holder.binding.txtChiTiet.setText(dienTich + " · Sẽ phát hành");
            holder.binding.txtTongTien.setText(Ui.tien(TinhPhi.tongTien(khoanPhi, item)));
        }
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
