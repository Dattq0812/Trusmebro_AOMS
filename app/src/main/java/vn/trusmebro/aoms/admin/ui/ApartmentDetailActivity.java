package vn.trusmebro.aoms.admin.ui;

import android.annotation.SuppressLint;
import android.content.Context;
import android.content.Intent;
import android.os.Bundle;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;

import androidx.activity.EdgeToEdge;
import androidx.activity.result.ActivityResultLauncher;
import androidx.activity.result.contract.ActivityResultContracts;
import androidx.annotation.NonNull;
import androidx.appcompat.app.AppCompatActivity;
import androidx.recyclerview.widget.GridLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.dialog.MaterialAlertDialogBuilder;
import com.google.android.material.snackbar.Snackbar;

import java.util.ArrayList;
import java.util.List;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.data.ApartmentRepository;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.databinding.ActivityApartmentDetailBinding;
import vn.trusmebro.aoms.admin.databinding.ItemResidentBinding;
import vn.trusmebro.aoms.admin.model.CanHo;

/** One apartment with its current residents: add a resident, or end a resident's stay (with confirmation). */
public class ApartmentDetailActivity extends AppCompatActivity {
    private static final String EXTRA_ID = "canHoId";

    private ActivityApartmentDetailBinding binding;
    private ApartmentRepository repository;
    private int canHoId;
    private final Adapter adapter = new Adapter();

    private final ActivityResultLauncher<Intent> moForm = registerForActivityResult(
            new ActivityResultContracts.StartActivityForResult(), result -> {
                if (result.getResultCode() == RESULT_OK) {
                    Snackbar.make(binding.getRoot(), "Đã thêm cư dân vào căn hộ", Snackbar.LENGTH_SHORT)
                            .setAnchorView(binding.fabThem).show();
                    tai();
                }
            });

    static Intent intent(Context context, int canHoId) {
        return new Intent(context, ApartmentDetailActivity.class).putExtra(EXTRA_ID, canHoId);
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        EdgeToEdge.enable(this);
        super.onCreate(savedInstanceState);
        binding = ActivityApartmentDetailBinding.inflate(getLayoutInflater());
        setContentView(binding.getRoot());
        Ui.padSystemBars(binding.getRoot());
        binding.toolbar.setNavigationOnClickListener(v -> finish());

        canHoId = getIntent().getIntExtra(EXTRA_ID, 0);
        repository = new ApartmentRepository(this);
        binding.recycler.setLayoutManager(new GridLayoutManager(this, Ui.soCot(binding.getRoot())));
        binding.recycler.setAdapter(adapter);
        binding.fabThem.setOnClickListener(v -> moForm.launch(ResidentFormActivity.intent(this, canHoId)));
        tai();
    }

    private void tai() {
        dangTai(true);
        Async.run(() -> repository.chiTiet(canHoId), new Async.Callback<CanHo>() {
            @Override
            public void onSuccess(CanHo canHo) {
                dangTai(false);
                binding.txtMaCanHo.setText(canHo.maCanHo);
                binding.txtThongTin.setText(canHo.tenToaNha + " · " + Ui.so(canHo.dienTich) + " m²");
                binding.txtSoCuDan.setText(getString(R.string.cu_dan_dang_o) + " (" + canHo.cuDan.size() + ")");
                adapter.setData(canHo.cuDan);
                hienTrangThai(canHo.cuDan.isEmpty() ? getString(R.string.chua_co_cu_dan) : null);
            }

            @Override
            public void onError(Exception error) {
                dangTai(false);
                if (!Ui.hetPhien(ApartmentDetailActivity.this, error)) {
                    hienTrangThai(ApiException.thongBao(error));
                }
            }
        });
    }

    /** Required by the course: confirm before every delete-like action. */
    private void xacNhanHuyGan(CanHo.CuDan cuDan) {
        new MaterialAlertDialogBuilder(this)
                .setTitle(R.string.huy_gan)
                .setMessage(cuDan.hoTen + " sẽ không còn là cư dân của căn hộ này từ hôm nay. "
                        + "Lịch sử cư trú vẫn được giữ lại.")
                .setNegativeButton(R.string.huy, null)
                .setPositiveButton(R.string.huy_gan, (d, w) -> huyGan(cuDan))
                .show();
    }

    private void huyGan(CanHo.CuDan cuDan) {
        dangTai(true);
        Async.run(() -> {
            repository.huyGanCuDan(canHoId, cuDan.id);
            return true;
        }, new Async.Callback<Boolean>() {
            @Override
            public void onSuccess(Boolean ok) {
                Snackbar.make(binding.getRoot(), "Đã hủy gắn " + cuDan.hoTen, Snackbar.LENGTH_LONG)
                        .setAnchorView(binding.fabThem).show();
                tai();
            }

            @Override
            public void onError(Exception error) {
                dangTai(false);
                if (!Ui.hetPhien(ApartmentDetailActivity.this, error)) {
                    Snackbar.make(binding.getRoot(), ApiException.thongBao(error), Snackbar.LENGTH_LONG)
                            .setAnchorView(binding.fabThem).show();
                }
            }
        });
    }

    private void dangTai(boolean loading) {
        binding.progress.setVisibility(loading ? View.VISIBLE : View.INVISIBLE);
    }

    private void hienTrangThai(String message) {
        binding.txtTrangThai.setText(message);
        binding.txtTrangThai.setVisibility(message == null ? View.GONE : View.VISIBLE);
    }

    private final class Adapter extends RecyclerView.Adapter<Adapter.Holder> {
        private List<CanHo.CuDan> items = new ArrayList<>();

        @SuppressLint("NotifyDataSetChanged") // whole list reloaded from the server
        void setData(List<CanHo.CuDan> data) {
            items = data;
            notifyDataSetChanged();
        }

        @NonNull
        @Override
        public Holder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
            return new Holder(ItemResidentBinding.inflate(LayoutInflater.from(parent.getContext()), parent, false));
        }

        @Override
        public void onBindViewHolder(@NonNull Holder holder, int position) {
            CanHo.CuDan cuDan = items.get(position);
            holder.b.txtHoTen.setText(cuDan.hoTen);
            boolean chuSoHuu = "CHU_SO_HUU".equals(cuDan.vaiTroCuDan);
            Ui.nhan(holder.b.txtVaiTro, chuSoHuu ? "Chủ sở hữu" : "Người thuê",
                    chuSoHuu ? R.color.status_ok_bg : R.color.status_muted_bg,
                    chuSoHuu ? R.color.status_ok_fg : R.color.status_muted_fg);
            holder.b.txtLienHe.setText(cuDan.email + (cuDan.sdt == null ? "" : " · " + cuDan.sdt));
            holder.b.txtThoiHan.setText("Từ " + Ui.ngayTuServer(cuDan.batDau)
                    + (cuDan.ketThuc == null ? "" : " đến hết " + Ui.ngayTuServer(cuDan.ketThuc)));
            // Backend keeps a resident active through their end date, and DELETE only ends open-ended
            // stays, so the button is offered only when there is no end date yet.
            holder.b.btnHuyGan.setVisibility(cuDan.ketThuc == null ? View.VISIBLE : View.GONE);
            holder.b.btnHuyGan.setOnClickListener(v -> xacNhanHuyGan(cuDan));
        }

        @Override
        public int getItemCount() {
            return items.size();
        }

        final class Holder extends RecyclerView.ViewHolder {
            final ItemResidentBinding b;

            Holder(ItemResidentBinding b) {
                super(b.getRoot());
                this.b = b;
            }
        }
    }
}
