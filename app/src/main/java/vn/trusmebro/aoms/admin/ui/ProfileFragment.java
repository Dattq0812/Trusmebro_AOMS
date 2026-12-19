package vn.trusmebro.aoms.admin.ui;

import android.content.res.ColorStateList;
import android.os.Bundle;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.appcompat.app.AlertDialog;
import androidx.core.content.ContextCompat;
import androidx.fragment.app.Fragment;

import com.google.android.material.dialog.MaterialAlertDialogBuilder;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.billing.KiemTra;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.IncidentRepository;
import vn.trusmebro.aoms.admin.data.MayChu;
import vn.trusmebro.aoms.admin.data.Session;
import vn.trusmebro.aoms.admin.databinding.DialogStaffBinding;
import vn.trusmebro.aoms.admin.databinding.FragmentProfileBinding;
import vn.trusmebro.aoms.admin.databinding.ItemMenuBinding;

/** "Tôi" tab: who is signed in, create technician accounts, log out (with confirmation). */
public class ProfileFragment extends Fragment {
    @Override
    public View onCreateView(@NonNull LayoutInflater inflater, @Nullable ViewGroup container, @Nullable Bundle state) {
        FragmentProfileBinding binding = FragmentProfileBinding.inflate(inflater, container, false);
        String hoTen = new Session(requireContext()).hoTen();
        binding.txtTen.setText(hoTen);
        binding.txtAvatar.setText(HomeFragment.chuCaiDau(hoTen));
        binding.txtVaiTro.setText(R.string.ban_quan_ly);
        muc(binding.mucKyThuat, R.drawable.ic_person_add, R.string.tai_khoan_ky_thuat, R.string.tai_khoan_ky_thuat_mo_ta,
                v -> taoKyThuat());
        muc(binding.mucMayChu, R.drawable.ic_server, R.string.may_chu_backend, R.string.doi, v -> doiMayChu());
        binding.mucMayChu.txtMoTa.setText(MayChu.hienTai(requireContext()));
        muc(binding.mucDangXuat, R.drawable.ic_logout, R.string.dang_xuat, R.string.dang_xuat_mo_ta,
                v -> new MaterialAlertDialogBuilder(requireContext())
                        .setTitle(R.string.dang_xuat)
                        .setMessage(R.string.dang_xuat_hoi)
                        .setNegativeButton(R.string.huy, null)
                        .setPositiveButton(R.string.dang_xuat, (d, w) -> ((MainActivity) requireActivity()).dangXuat())
                        .show());
        int loi = ContextCompat.getColor(requireContext(), R.color.chart_debt);
        binding.mucDangXuat.icon.setImageTintList(ColorStateList.valueOf(loi));
        binding.mucDangXuat.txtTieuDe.setTextColor(loi);
        return binding.getRoot();
    }

    /** The token belongs to the old server, so switching asks first and then logs out. */
    private void doiMayChu() {
        MayChuDialog.mo(requireActivity(), url -> new MaterialAlertDialogBuilder(requireContext())
                .setTitle(R.string.may_chu_backend)
                .setMessage(url + "\n\n" + getString(R.string.doi_may_chu_dang_xuat))
                .setNegativeButton(R.string.huy, null)
                .setPositiveButton(R.string.dang_xuat, (d, w) -> {
                    MayChu.doi(requireContext(), url);
                    ((MainActivity) requireActivity()).dangXuat();
                })
                .show());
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
