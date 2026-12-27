package vn.trusmebro.aoms.admin.ui;

import android.annotation.SuppressLint;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;

import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;

import java.util.ArrayList;
import java.util.List;

import vn.trusmebro.aoms.admin.databinding.ItemCardBinding;

/** RecyclerView adapter over item_card.xml; each screen only says how one row is filled. */
final class CardAdapter<T> extends RecyclerView.Adapter<CardAdapter.Holder> {
    interface Binder<T> {
        void bind(ItemCardBinding b, T item);
    }

    private final Binder<T> binder;
    private List<T> items = new ArrayList<>();

    CardAdapter(Binder<T> binder) {
        this.binder = binder;
    }

    @SuppressLint("NotifyDataSetChanged") // whole list reloaded from the server
    void setData(List<T> data) {
        items = data;
        notifyDataSetChanged();
    }

    @NonNull
    @Override
    public Holder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        return new Holder(ItemCardBinding.inflate(LayoutInflater.from(parent.getContext()), parent, false));
    }

    @Override
    public void onBindViewHolder(@NonNull Holder holder, int position) {
        ItemCardBinding b = holder.b;
        // Reset recycled state so a binder only sets what it uses.
        b.txtNhan.setVisibility(View.GONE);
        b.txtPhu.setVisibility(View.VISIBLE);
        b.layoutNut.setVisibility(View.GONE);
        b.btnPhu.setVisibility(View.VISIBLE);
        b.btnChinh.setVisibility(View.VISIBLE);
        b.getRoot().setOnClickListener(null);
        b.getRoot().setClickable(false);
        binder.bind(b, items.get(position));
    }

    @Override
    public int getItemCount() {
        return items.size();
    }

    static final class Holder extends RecyclerView.ViewHolder {
        final ItemCardBinding b;

        Holder(ItemCardBinding b) {
            super(b.getRoot());
            this.b = b;
        }
    }
}
