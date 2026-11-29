package vn.trusmebro.aoms.admin.ui;

import android.app.Activity;
import android.content.Intent;
import android.content.res.ColorStateList;
import android.text.Editable;
import android.text.TextWatcher;
import android.view.View;
import android.widget.TextView;
import android.widget.Toast;

import androidx.core.content.ContextCompat;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.fragment.app.FragmentManager;

import com.google.android.material.datepicker.MaterialDatePicker;
import com.google.android.material.textfield.TextInputLayout;

import java.math.BigDecimal;
import java.text.NumberFormat;
import java.text.ParseException;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;
import java.util.TimeZone;

import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Session;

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
    static int soCot(View view) {
        float widthDp = view.getResources().getConfiguration().screenWidthDp;
        return Math.max(1, (int) (widthDp / 360));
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
        Toast.makeText(activity, "Phiên đăng nhập đã hết hạn", Toast.LENGTH_LONG).show();
        activity.startActivity(new Intent(activity, LoginActivity.class)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK));
        activity.finish();
        return true;
    }

    /** Colour a status pill (bg_pill TextView) from a bg/fg colour-resource pair. */
    static void nhan(TextView pill, CharSequence text, int bgColor, int fgColor) {
        pill.setText(text);
        pill.setBackgroundTintList(ColorStateList.valueOf(ContextCompat.getColor(pill.getContext(), bgColor)));
        pill.setTextColor(ContextCompat.getColor(pill.getContext(), fgColor));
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
                layout.requestFocus();
                return false;
            }
        }
        return true;
    }

    // --- Dates: the UI shows dd/MM/yyyy, the backend takes yyyy-MM-dd. ---

    static String homNayIso() {
        return new SimpleDateFormat("yyyy-MM-dd", Locale.US).format(new Date());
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
