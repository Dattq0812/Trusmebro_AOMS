package vn.trusmebro.aoms.admin.ui;

import android.app.Activity;
import android.content.Context;
import android.content.DialogInterface;
import android.content.Intent;
import android.content.res.ColorStateList;
import android.graphics.Rect;
import android.graphics.drawable.Drawable;
import android.text.Editable;
import android.text.TextUtils;
import android.text.TextWatcher;
import android.view.View;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.content.res.AppCompatResources;
import androidx.core.content.ContextCompat;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.fragment.app.FragmentManager;
import androidx.recyclerview.widget.GridLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.color.MaterialColors;
import com.google.android.material.datepicker.MaterialDatePicker;
import com.google.android.material.dialog.MaterialAlertDialogBuilder;
import com.google.android.material.textfield.MaterialAutoCompleteTextView;
import com.google.android.material.textfield.TextInputLayout;

import java.math.BigDecimal;
import java.text.NumberFormat;
import java.text.ParseException;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.Date;
import java.util.List;
import java.util.Locale;
import java.util.TimeZone;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Session;
import vn.trusmebro.aoms.admin.model.HopDong;
import vn.trusmebro.aoms.admin.model.SuCo;

final class Ui {
    private static final Locale VI = Locale.forLanguageTag("vi-VN");

    private Ui() {
    }

    /** Activities draw edge-to-edge; pad the root so content stays clear of status/navigation bars and the IME. */
    static void padSystemBars(View root) {
        ViewCompat.setOnApplyWindowInsetsListener(root, (view, insets) -> {
            Insets bars = insets.getInsets(WindowInsetsCompat.Type.systemBars() | WindowInsetsCompat.Type.ime());
            view.setPadding(bars.left, bars.top, bars.right, bars.bottom);
            return WindowInsetsCompat.CONSUMED;
        });
    }

    /** Backend amounts keep 2 decimals (ROUND(..., 2)); show them only when they are not whole đồng. */
    static String tien(BigDecimal soTien) {
        NumberFormat format = NumberFormat.getNumberInstance(VI);
        format.setMaximumFractionDigits(2);
        return format.format(soTien) + " đ";
    }

    /** Columns for a card grid: one per ~360dp of width, so phones get a list and tablets a grid. */
    private static int soCot(View view) {
        float widthDp = view.getResources().getConfiguration().screenWidthDp;
        return Math.max(1, (int) (widthDp / 360));
    }

    /** Card grid; recounts its columns when turned, because those screens are not recreated (see the manifest). */
    static void luoi(RecyclerView recycler) {
        GridLayoutManager luoi = new GridLayoutManager(recycler.getContext(), soCot(recycler));
        recycler.setLayoutManager(luoi);
        recycler.addOnLayoutChangeListener((v, left, top, right, bottom, oldLeft, oldTop, oldRight, oldBottom) -> {
            if (right - left != oldRight - oldLeft) {
                v.post(() -> luoi.setSpanCount(soCot(v)));
            }
        });
    }

    static String tien(long soTien) {
        return NumberFormat.getIntegerInstance(VI).format(soTien) + " đ";
    }

    static String so(BigDecimal value) {
        NumberFormat format = NumberFormat.getNumberInstance(VI);
        format.setMaximumFractionDigits(2);
        return format.format(value);
    }

    /** Returns true (and sends the user back to login) when the error is an expired/invalid session. */
    static boolean hetPhien(Activity activity, Exception error) {
        if (!(error instanceof ApiException) || ((ApiException) error).status != 401) {
            return false;
        }
        new Session(activity).clear();
        NhacNoJob.huy(activity);
        Toast.makeText(activity, R.string.het_phien, Toast.LENGTH_LONG).show();
        activity.startActivity(new Intent(activity, LoginActivity.class)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK));
        activity.finish();
        return true;
    }

    /** Large faint icon above a list's empty or error message, so the screen does not look broken. */
    static void iconTrong(TextView thongBao, int icon) {
        float dp = thongBao.getResources().getDisplayMetrics().density;
        Drawable hinh = AppCompatResources.getDrawable(thongBao.getContext(), icon).mutate();
        hinh.setTint(MaterialColors.getColor(thongBao, com.google.android.material.R.attr.colorOutline));
        hinh.setBounds(0, 0, (int) (56 * dp), (int) (56 * dp));
        thongBao.setCompoundDrawables(null, hinh, null, null);
        thongBao.setCompoundDrawablePadding((int) (12 * dp));
    }

    /** Colour a status pill (bg_pill TextView) from a bg/fg colour-resource pair. */
    static void nhan(TextView pill, CharSequence text, int bgColor, int fgColor) {
        pill.setText(text);
        pill.setBackgroundTintList(ColorStateList.valueOf(ContextCompat.getColor(pill.getContext(), bgColor)));
        pill.setTextColor(ContextCompat.getColor(pill.getContext(), fgColor));
    }

    /** Incident status pill: new needs attention, open is in progress, finished is done. */
    static void nhanSuCo(TextView pill, String trangThai) {
        pill.setVisibility(View.VISIBLE);
        String text = SuCo.nhanTrangThai(trangThai);
        if (SuCo.MOI.equals(trangThai)) {
            nhan(pill, text, R.color.status_bad_bg, R.color.status_bad_fg);
        } else if (SuCo.DA_TIEP_NHAN.equals(trangThai) || SuCo.DANG_XU_LY.equals(trangThai)) {
            nhan(pill, text, R.color.status_warn_bg, R.color.status_warn_fg);
        } else if (SuCo.DA_HOAN_TAT.equals(trangThai)) {
            nhan(pill, text, R.color.status_ok_bg, R.color.status_ok_fg);
        } else {
            nhan(pill, text, R.color.status_muted_bg, R.color.status_muted_fg);
        }
    }

    /** Invoice status pill (CHUA_THANH_TOAN, CHO_DUYET, CHO_XAC_NHAN, DA_THANH_TOAN, QUA_HAN). */
    static void nhanHoaDon(TextView pill, String trangThai) {
        pill.setVisibility(View.VISIBLE);
        if ("DA_THANH_TOAN".equals(trangThai)) {
            nhan(pill, pill.getContext().getString(R.string.da_thanh_toan), R.color.status_ok_bg, R.color.status_ok_fg);
        } else if ("CHO_DUYET".equals(trangThai) || "CHO_XAC_NHAN".equals(trangThai)) {
            nhan(pill, pill.getContext().getString(R.string.cho_duyet), R.color.status_warn_bg, R.color.status_warn_fg);
        } else if ("QUA_HAN".equals(trangThai)) {
            nhan(pill, pill.getContext().getString(R.string.qua_han), R.color.status_bad_bg, R.color.status_bad_fg);
        } else {
            nhan(pill, pill.getContext().getString(R.string.chua_thanh_toan), R.color.status_bad_bg, R.color.status_bad_fg);
        }
    }

    /** Registration status pill (CHO_DUYET, DA_DUYET, TU_CHOI). */
    static void nhanDuyet(TextView pill, String trangThai) {
        pill.setVisibility(View.VISIBLE);
        if ("CHO_DUYET".equals(trangThai)) {
            nhan(pill, pill.getContext().getString(R.string.cho_duyet), R.color.status_warn_bg, R.color.status_warn_fg);
        } else if ("DA_DUYET".equals(trangThai)) {
            nhan(pill, pill.getContext().getString(R.string.da_duyet), R.color.status_ok_bg, R.color.status_ok_fg);
        } else {
            nhan(pill, pill.getContext().getString(R.string.tu_choi), R.color.status_bad_bg, R.color.status_bad_fg);
        }
    }

    /** Lease status pill (NHAP, DA_KY, DA_CHAM_DUT). */
    static void nhanHopDong(TextView pill, String trangThai) {
        pill.setVisibility(View.VISIBLE);
        if (HopDong.NHAP.equals(trangThai)) {
            nhan(pill, pill.getContext().getString(R.string.ban_nhap), R.color.status_warn_bg, R.color.status_warn_fg);
        } else if (HopDong.DA_KY.equals(trangThai)) {
            nhan(pill, pill.getContext().getString(R.string.da_ky), R.color.status_ok_bg, R.color.status_ok_fg);
        } else {
            nhan(pill, pill.getContext().getString(R.string.da_cham_dut), R.color.status_muted_bg, R.color.status_muted_fg);
        }
    }

    /** Fills a dropdown. The threshold turns off type-to-filter: restoring the text after a rotation would hide every other option. */
    static void danhSachChon(MaterialAutoCompleteTextView view, String[] muc) {
        view.setThreshold(Integer.MAX_VALUE);
        view.setSimpleItems(muc);
    }

    /** Clear a field's error as soon as the user edits it. */
    static void xoaLoiKhiSua(TextInputLayout... layouts) {
        for (TextInputLayout layout : layouts) {
            layout.getEditText().addTextChangedListener(new TextWatcher() {
                @Override
                public void beforeTextChanged(CharSequence s, int start, int count, int after) {
                }

                @Override
                public void onTextChanged(CharSequence s, int start, int before, int count) {
                    layout.setError(null);
                }

                @Override
                public void afterTextChanged(Editable s) {
                }
            });
        }
    }

    /** Shows each error on its field and focuses the first invalid one; returns true when all are valid. */
    static boolean hopLe(TextInputLayout... layouts) {
        for (TextInputLayout layout : layouts) {
            if (layout.getError() != null) {
                cuonToi(layout);
                return false;
            }
        }
        return true;
    }

    /** A refusal from the server, shown on the field it is about. */
    static void baoLoi(TextInputLayout layout, Exception error) {
        layout.setError(ApiException.thongBao(error));
        cuonToi(layout);
    }

    /** Focus alone scrolls to the text box; the message is under it and may stay behind the keyboard. */
    private static void cuonToi(TextInputLayout layout) {
        layout.requestFocus();
        layout.post(() -> layout.requestRectangleOnScreen(new Rect(0, 0, layout.getWidth(), layout.getHeight())));
    }

    /** Joins the non-empty parts with " · " (data only, so no string resource needed). */
    static String cham(String... phan) {
        return noi(" · ", phan);
    }

    /** Joins the non-empty parts one per line. */
    static String dong(String... phan) {
        return noi("\n", phan);
    }

    private static String noi(String giua, String[] phan) {
        List<String> co = new ArrayList<>();
        for (String p : phan) {
            if (p != null && !p.isEmpty()) co.add(p);
        }
        return TextUtils.join(giua, co);
    }

    static String chu(TextInputLayout layout) {
        return String.valueOf(layout.getEditText().getText()).trim();
    }

    interface XuLyForm {
        /** Validate and start saving; return false to keep the dialog open (e.g. invalid input). */
        boolean xuLy(AlertDialog dialog);
    }

    /** A dialog form whose positive button validates first instead of always closing. */
    static AlertDialog hopThoaiForm(Context context, CharSequence title, View view, int positive, XuLyForm xuLy) {
        ScrollView cuon = new ScrollView(context); // the keyboard leaves room for only two or three fields
        cuon.addView(view);
        AlertDialog dialog = new MaterialAlertDialogBuilder(context)
                .setTitle(title)
                .setView(cuon)
                .setNegativeButton(R.string.huy, null)
                .setPositiveButton(positive, null)
                .create();
        dialog.setOnShowListener(d -> dialog.getButton(DialogInterface.BUTTON_POSITIVE)
                .setOnClickListener(v -> {
                    if (xuLy.xuLy(dialog)) {
                        dialog.dismiss();
                    }
                }));
        dialog.show();
        return dialog;
    }

    // --- Dates: the UI shows dd/MM/yyyy, the backend takes yyyy-MM-dd. ---

    static String homNayIso() {
        return new SimpleDateFormat("yyyy-MM-dd", Locale.US).format(new Date());
    }

    /** Now, in the backend's timestamp format, for {@link #thoiGianTuServer}. */
    static String bayGioUtc() {
        SimpleDateFormat utc = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'", Locale.US);
        utc.setTimeZone(TimeZone.getTimeZone("UTC"));
        return utc.format(new Date());
    }

    static String hienNgay(String iso) {
        if (iso == null || iso.length() < 10) {
            return "";
        }
        return iso.substring(8, 10) + "/" + iso.substring(5, 7) + "/" + iso.substring(0, 4);
    }

    /**
     * Backend DATE columns arrive as UTC timestamps (node-pg turns a DATE into local midnight, then JSON
     * makes it UTC, e.g. "2026-12-09T17:00:00.000Z" for 10/12 at +07). Converting back to device-local
     * time gives the intended day.
     */
    static String ngayTuServer(String value) {
        if (value == null || value.length() < 19 || !value.endsWith("Z")) {
            return hienNgay(value);
        }
        try {
            SimpleDateFormat utc = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss", Locale.US);
            utc.setTimeZone(TimeZone.getTimeZone("UTC"));
            Date date = utc.parse(value.substring(0, 19));
            return new SimpleDateFormat("dd/MM/yyyy", Locale.US).format(date);
        } catch (ParseException e) {
            return hienNgay(value);
        }
    }

    /** Backend TIMESTAMPTZ (UTC ISO) to device-local "dd/MM/yyyy HH:mm". */
    static String thoiGianTuServer(String value) {
        if (value == null || value.length() < 19) {
            return value == null ? "" : value;
        }
        try {
            SimpleDateFormat utc = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss", Locale.US);
            utc.setTimeZone(TimeZone.getTimeZone("UTC"));
            return new SimpleDateFormat("dd/MM/yyyy HH:mm", Locale.US).format(utc.parse(value.substring(0, 19)));
        } catch (ParseException e) {
            return value;
        }
    }

    /** Current month first, then the previous ones, as yyyy-MM. */
    static String[] thangGanDay(int count) {
        SimpleDateFormat format = new SimpleDateFormat("yyyy-MM", Locale.US);
        Calendar month = Calendar.getInstance();
        String[] result = new String[count];
        for (int i = 0; i < count; i++) {
            result[i] = format.format(month.getTime());
            month.add(Calendar.MONTH, -1);
        }
        return result;
    }

    /** "2026-10" → "10/2026". */
    static String thang(String yyyyMm) {
        return yyyyMm == null || yyyyMm.length() < 7 ? "" : yyyyMm.substring(5, 7) + "/" + yyyyMm.substring(0, 4);
    }

    /** "08:00:00" → "08:00". */
    static String gio(String time) {
        return time == null || time.length() < 5 ? "" : time.substring(0, 5);
    }

    interface NgayDaChon {
        void onChon(String iso);
    }

    /** Material date picker working entirely in UTC so the chosen day never shifts. */
    static void chonNgay(FragmentManager fm, String title, String iso, NgayDaChon callback) {
        SimpleDateFormat isoUtc = new SimpleDateFormat("yyyy-MM-dd", Locale.US);
        isoUtc.setTimeZone(TimeZone.getTimeZone("UTC"));
        long selection = MaterialDatePicker.todayInUtcMilliseconds();
        try {
            if (iso != null && !iso.isEmpty()) {
                selection = isoUtc.parse(iso).getTime();
            }
        } catch (ParseException ignored) {
            // keep today
        }
        MaterialDatePicker<Long> picker = MaterialDatePicker.Builder.datePicker()
                .setTitleText(title)
                .setSelection(selection)
                .build();
        picker.addOnPositiveButtonClickListener(millis -> callback.onChon(isoUtc.format(new Date(millis))));
        picker.show(fm, title);
    }
}
