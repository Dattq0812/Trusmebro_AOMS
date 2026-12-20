package vn.trusmebro.aoms.admin.ui;

import android.app.Activity;

import vn.trusmebro.aoms.admin.BuildConfig;
import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.billing.KiemTra;
import vn.trusmebro.aoms.admin.data.MayChu;
import vn.trusmebro.aoms.admin.databinding.DialogServerBinding;

/** "Địa chỉ máy chủ Backend" dialog: Emulator / Render / Localhost presets or a typed URL. */
final class MayChuDialog {
    interface DaChon {
        /** Called with the new, normalized URL once it is valid and different from the current one. */
        void onChon(String url);
    }

    private MayChuDialog() {
    }

    static void mo(Activity activity, DaChon daChon) {
        DialogServerBinding form = DialogServerBinding.inflate(activity.getLayoutInflater());
        String hienTai = MayChu.hienTai(activity);
        form.edtUrl.setText(hienTai);
        chonNut(form, hienTai);

        form.nhomMayChu.addOnButtonCheckedListener((group, id, checked) -> {
            if (!checked) {
                return;
            }
            String url = id == R.id.btnEmulator ? MayChu.EMULATOR : id == R.id.btnRender ? MayChu.RENDER : MayChu.LOCALHOST;
            if (!url.equals(MayChu.chuanHoa(String.valueOf(form.edtUrl.getText())))) {
                form.edtUrl.setText(url);
            }
            form.layoutUrl.setError(null);
        });
        // Typing a URL that is not a preset clears the preset selection.
        form.edtUrl.addTextChangedListener(new android.text.TextWatcher() {
            @Override
            public void beforeTextChanged(CharSequence s, int start, int count, int after) {
            }

            @Override
            public void onTextChanged(CharSequence s, int start, int before, int count) {
                form.layoutUrl.setError(null);
            }

            @Override
            public void afterTextChanged(android.text.Editable s) {
                chonNut(form, MayChu.chuanHoa(s.toString()));
            }
        });

        Ui.hopThoaiForm(activity, activity.getString(R.string.may_chu_backend), form.getRoot(), R.string.luu, dialog -> {
            String url = String.valueOf(form.edtUrl.getText()).trim();
            form.layoutUrl.setError(KiemTra.diaChiMayChu(url, BuildConfig.DEBUG));
            if (!Ui.hopLe(form.layoutUrl)) {
                return false;
            }
            String moi = MayChu.chuanHoa(url);
            if (!moi.equals(hienTai)) {
                daChon.onChon(moi);
            }
            return true;
        });
    }

    /** Checks the preset matching {@code url} (or none) and explains what that choice is for. */
    private static void chonNut(DialogServerBinding form, String url) {
        int id;
        int goiY;
        if (MayChu.EMULATOR.equals(url)) {
            id = R.id.btnEmulator;
            goiY = R.string.goi_y_emulator;
        } else if (MayChu.RENDER.equals(url)) {
            id = R.id.btnRender;
            goiY = R.string.goi_y_render;
        } else if (MayChu.LOCALHOST.equals(url)) {
            id = R.id.btnLocalhost;
            goiY = R.string.goi_y_localhost;
        } else {
            id = -1;
            goiY = R.string.goi_y_tu_nhap;
        }
        if (id == -1) {
            form.nhomMayChu.clearChecked();
        } else if (form.nhomMayChu.getCheckedButtonId() != id) {
            form.nhomMayChu.check(id);
        }
        form.layoutUrl.setHelperText(form.getRoot().getContext().getString(goiY));
    }
}
