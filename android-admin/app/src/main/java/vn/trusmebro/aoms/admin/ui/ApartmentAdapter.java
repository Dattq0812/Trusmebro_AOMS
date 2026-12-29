package vn.trusmebro.aoms.admin.ui;

import android.content.Context;
import android.text.TextUtils;
import android.view.LayoutInflater;
import android.view.ViewGroup;

import androidx.annotation.NonNull;
import androidx.recyclerview.widget.DiffUtil;
import androidx.recyclerview.widget.ListAdapter;
import androidx.recyclerview.widget.RecyclerView;

import java.util.ArrayList;
import java.util.List;
import java.util.Objects;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.databinding.ItemApartmentBinding;
import vn.trusmebro.aoms.admin.model.CanHo;

final class ApartmentAdapter extends ListAdapter<CanHo, ApartmentAdapter.Holder> {
    private static final DiffUtil.ItemCallback<CanHo> DIFF = new DiffUtil.ItemCallback<CanHo>() {
        @Override
        public boolean areItemsTheSame(@NonNull CanHo a, @NonNull CanHo b) {
            return a.id == b.id;
        }

        @Override
        public boolean areContentsTheSame(@NonNull CanHo a, @NonNull CanHo b) {
            return a.maCanHo.equals(b.maCanHo)
                    && a.tenToaNha.equals(b.tenToaNha)
                    && Objects.equals(a.tang, b.tang)
                    && a.dienTich.compareTo(b.dienTich) == 0
                    && a.hoTen(null).equals(b.hoTen(null));
        }
    };

    interface OnClick {
        void onClick(CanHo canHo);
    }

    private final OnClick onClick;

    ApartmentAdapter(OnClick onClick) {
        super(DIFF);
        this.onClick = onClick;
    }

    @NonNull
    @Override
    public Holder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        return new Holder(ItemApartmentBinding.inflate(LayoutInflater.from(parent.getContext()), parent, false));
    }

    @Override
    public void onBindViewHolder(@NonNull Holder holder, int position) {
        CanHo canHo = getItem(position);
        Context c = holder.itemView.getContext();
        holder.binding.txtMaCanHo.setText(canHo.maCanHo);
        holder.binding.txtToaNha.setText(Ui.cham(canHo.tenToaNha,
                canHo.tang == null ? null : c.getString(R.string.tang_x, canHo.tang),
                c.getString(R.string.dien_tich_m2, Ui.so(canHo.dienTich))));
        if (canHo.trong()) {
            Ui.nhan(holder.binding.txtNhan, c.getString(R.string.nhan_trong), R.color.status_warn_bg, R.color.status_warn_fg);
        } else {
            Ui.nhan(holder.binding.txtNhan, c.getString(R.string.nhan_dang_o), R.color.status_ok_bg, R.color.status_ok_fg);
        }
        holder.binding.txtCuDan.setText(cuDan(c, canHo));
        holder.binding.getRoot().setOnClickListener(v -> onClick.onClick(canHo));
    }

    /** "Chủ hộ: A" and "Người thuê: B, C" on separate lines, or "Chưa có người ở". */
    static String cuDan(Context c, CanHo canHo) {
        List<String> dong = new ArrayList<>();
        List<String> chuHo = canHo.hoTen("CHU_SO_HUU");
        List<String> thue = canHo.hoTen("NGUOI_THUE");
        if (!chuHo.isEmpty()) {
            dong.add(c.getString(R.string.cu_dan_chu_ho, TextUtils.join(", ", chuHo)));
        }
        if (!thue.isEmpty()) {
            dong.add(c.getString(R.string.cu_dan_thue, TextUtils.join(", ", thue)));
        }
        return dong.isEmpty() ? c.getString(R.string.can_ho_trong) : TextUtils.join("\n", dong);
    }

    static final class Holder extends RecyclerView.ViewHolder {
        final ItemApartmentBinding binding;

        Holder(ItemApartmentBinding binding) {
            super(binding.getRoot());
            this.binding = binding;
        }
    }
}
