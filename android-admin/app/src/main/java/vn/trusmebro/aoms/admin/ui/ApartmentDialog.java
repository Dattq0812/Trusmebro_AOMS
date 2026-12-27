package vn.trusmebro.aoms.admin.ui;

import android.app.Activity;

import androidx.appcompat.app.AlertDialog;

import java.math.BigDecimal;
import java.util.Map;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.billing.KiemTra;
import vn.trusmebro.aoms.admin.data.ApartmentRepository;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.databinding.DialogApartmentBinding;
import vn.trusmebro.aoms.admin.model.CanHo;

/** The apartment form shared by "Thêm căn hộ" (list) and "Sửa căn hộ" (detail). */
final class ApartmentDialog {
    private ApartmentDialog() {
    }

    interface DaLuu {
        void onDaLuu(CanHo canHo);
    }

    /** cu = null adds an apartment, with {@code toaNhaChon} preselected (may be null). */
    static void mo(Activity activity, Map<String, Integer> toaNha, CanHo cu, String toaNhaChon, DaLuu daLuu) {
        DialogApartmentBinding form = DialogApartmentBinding.inflate(activity.getLayoutInflater());
        Ui.danhSachChon(form.edtToaNha, toaNha.keySet().toArray(new String[0]));
        form.edtToaNha.setText(cu == null ? toaNhaChon : cu.tenToaNha, false);
        form.edtToaNha.setOnItemClickListener((p, v, pos, id) -> form.layoutToaNha.setError(null));
        if (cu == null) {
            form.layoutDienTich.setHelperText(null); // the note is about invoices of an existing apartment
        } else {
            form.edtMaCanHo.setText(cu.maCanHo);
            form.edtDienTich.setText(cu.dienTich.stripTrailingZeros().toPlainString());
            form.edtTang.setText(cu.tang == null ? "" : String.valueOf(cu.tang));
        }
        Ui.xoaLoiKhiSua(form.layoutMaCanHo, form.layoutTang, form.layoutDienTich);
        Ui.hopThoaiForm(activity, activity.getString(cu == null ? R.string.them_can_ho : R.string.sua_can_ho), form.getRoot(),
                R.string.luu, dialog -> {
                    String ma = Ui.chu(form.layoutMaCanHo);
                    String tangText = Ui.chu(form.layoutTang);
                    String dienTichText = Ui.chu(form.layoutDienTich);
                    Integer toaNhaId = toaNha.get(String.valueOf(form.edtToaNha.getText()));
                    form.layoutToaNha.setError(toaNhaId == null ? activity.getString(R.string.chon_toa_nha) : null);
                    form.layoutMaCanHo.setError(KiemTra.batBuoc(ma, activity.getString(R.string.ma_can_ho), 20));
                    form.layoutTang.setError(KiemTra.tang(tangText));
                    form.layoutDienTich.setError(KiemTra.dienTich(dienTichText));
                    if (!Ui.hopLe(form.layoutToaNha, form.layoutMaCanHo, form.layoutTang, form.layoutDienTich)) {
                        return false;
                    }
                    luu(activity, dialog, form, cu, toaNhaId, ma, Integer.valueOf(tangText), new BigDecimal(dienTichText), daLuu);
                    return false;
                });
    }

    private static void luu(Activity activity, AlertDialog dialog, DialogApartmentBinding form, CanHo cu,
                            int toaNhaId, String ma, Integer tang, BigDecimal dienTich, DaLuu daLuu) {
        ApartmentRepository repository = new ApartmentRepository(activity);
        dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(false);
        Async.run(() -> cu == null ? repository.taoCanHo(toaNhaId, ma, tang, dienTich)
                : repository.suaCanHo(cu.id, toaNhaId, ma, tang, dienTich), new Async.Callback<CanHo>() {
            @Override
            public void onSuccess(CanHo result) {
                dialog.dismiss();
                if (!activity.isFinishing()) {
                    daLuu.onDaLuu(result);
                }
            }

            @Override
            public void onError(Exception error) {
                if (!dialog.isShowing() || Ui.hetPhien(activity, error)) {
                    return;
                }
                dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(true);
                // 409 duplicate code, 400 unknown building: both messages name the problem.
                form.layoutMaCanHo.setError(ApiException.thongBao(error));
            }
        });
    }
}
