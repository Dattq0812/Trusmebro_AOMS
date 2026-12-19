package vn.trusmebro.aoms.admin.ui;

import android.os.Bundle;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.appcompat.app.AlertDialog;
import androidx.fragment.app.Fragment;

import com.google.android.material.dialog.MaterialAlertDialogBuilder;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.billing.KiemTra;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.IncidentRepository;
import vn.trusmebro.aoms.admin.databinding.DialogStaffBinding;
import vn.trusmebro.aoms.admin.databinding.FragmentMoreBinding;
import vn.trusmebro.aoms.admin.databinding.ItemMenuBinding;

/** "Thêm" tab: the manager screens that do not fit in the five-item navigation bar. */
public class MoreFragment extends Fragment {
    @Override
    public View onCreateView(@NonNull LayoutInflater inflater, @Nullable ViewGroup container, @Nullable Bundle state) {
        FragmentMoreBinding binding = FragmentMoreBinding.inflate(inflater, container, false);
        muc(binding.mucKhoanPhi, R.drawable.ic_fee, R.string.tab_khoan_phi, R.string.khoan_phi_mo_ta,
                v -> startActivity(HostActivity.intent(requireContext(), HostActivity.KHOAN_PHI)));
        muc(binding.mucDichVu, R.drawable.ic_calendar, R.string.tien_ich_dich_vu, R.string.tien_ich_dich_vu_mo_ta,
                v -> startActivity(HostActivity.intent(requireContext(), HostActivity.DICH_VU)));
        muc(binding.mucThongBao, R.drawable.ic_notification, R.string.thong_bao, R.string.thong_bao_mo_ta,
                v -> startActivity(HostActivity.intent(requireContext(), HostActivity.THONG_BAO)));
        muc(binding.mucBaoCao, R.drawable.ic_chart, R.string.tab_bao_cao, R.string.bao_cao_mo_ta,
                v -> startActivity(HostActivity.intent(requireContext(), HostActivity.BAO_CAO)));
        muc(binding.mucKyThuat, R.drawable.ic_person_add, R.string.tai_khoan_ky_thuat, R.string.tai_khoan_ky_thuat_mo_ta,
                v -> taoKyThuat());
        return binding.getRoot();
    }

    private static void muc(ItemMenuBinding item, int icon, int tieuDe, int moTa, View.OnClickListener click) {
        item.icon.setImageResource(icon);
        item.txtTieuDe.setText(tieuDe);
        item.txtMoTa.setText(moTa);
        item.getRoot().setOnClickListener(click);
    }

    /** Technicians need an account before incidents can be assigned to them; the new ID is shown once. */
    private void taoKyThuat() {
        DialogStaffBinding form = DialogStaffBinding.inflate(getLayoutInflater());
        Ui.xoaLoiKhiSua(form.layoutHoTen, form.layoutEmail, form.layoutSdt, form.layoutMatKhau);
        Ui.hopThoaiForm(requireContext(), getString(R.string.tai_khoan_ky_thuat), form.getRoot(), R.string.tao, dialog -> {
            String hoTen = Ui.chu(form.layoutHoTen);
            String email = Ui.chu(form.layoutEmail);
            String sdt = Ui.chu(form.layoutSdt);
            String matKhau = String.valueOf(form.layoutMatKhau.getEditText().getText());
            form.layoutHoTen.setError(KiemTra.batBuoc(hoTen, "Họ tên", 100));
            form.layoutEmail.setError(KiemTra.email(email));
            form.layoutSdt.setError(KiemTra.sdt(sdt));
            form.layoutMatKhau.setError(KiemTra.matKhau(matKhau));
            if (!Ui.hopLe(form.layoutHoTen, form.layoutEmail, form.layoutSdt, form.layoutMatKhau)) {
                return false;
            }
            dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(false);
            form.txtLoi.setVisibility(View.GONE);
            Async.run(() -> new IncidentRepository(requireContext())
                            .taoTaiKhoanKyThuat(email, matKhau, hoTen, sdt.isEmpty() ? null : sdt),
                    new Async.Callback<Integer>() {
                        @Override
                        public void onSuccess(Integer id) {
                            dialog.dismiss();
                            if (!isAdded()) {
                                return;
                            }
                            new MaterialAlertDialogBuilder(requireContext())
                                    .setTitle("Đã tạo tài khoản kỹ thuật")
                                    .setMessage(hoTen + " có ID #" + id + ".\nDùng ID này khi phân công sự cố. "
                                            + "Gửi email và mật khẩu tạm cho nhân viên để đăng nhập app này.")
                                    .setPositiveButton(android.R.string.ok, null)
                                    .show();
                        }

                        @Override
                        public void onError(Exception error) {
                            if (!isAdded() || Ui.hetPhien(requireActivity(), error)) {
                                dialog.dismiss();
                                return;
                            }
                            dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(true);
                            if (error instanceof ApiException && ((ApiException) error).status == 409) {
                                form.layoutEmail.setError("Email đã được dùng");
                            } else {
                                form.txtLoi.setText(ApiException.thongBao(error));
                                form.txtLoi.setVisibility(View.VISIBLE);
                            }
                        }
                    });
            return false;
        });
    }
}
