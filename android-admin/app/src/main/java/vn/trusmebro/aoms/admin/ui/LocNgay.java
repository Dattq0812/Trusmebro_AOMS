package vn.trusmebro.aoms.admin.ui;

import android.os.Bundle;

import androidx.core.util.Pair;
import androidx.fragment.app.FragmentManager;

import com.google.android.material.chip.Chip;
import com.google.android.material.datepicker.CalendarConstraints;
import com.google.android.material.datepicker.DateValidatorPointBackward;
import com.google.android.material.datepicker.MaterialDatePicker;

import java.text.ParseException;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;
import java.util.TimeZone;

import vn.trusmebro.aoms.admin.R;

/** Date-range filter on one chip: tap to pick the days, tap the chip's X to see every day again. */
final class LocNgay {
    private static final String TAG = "loc_ngay";
    private static final TimeZone UTC = TimeZone.getTimeZone("UTC");

    /** Device-local yyyy-MM-dd, both included; null = every day. */
    private String tu;
    private String den;

    void gan(Chip chip, FragmentManager fm, Bundle state, Runnable khiDoi) {
        if (state != null) {
            tu = state.getString(TAG + "_tu");
            den = state.getString(TAG + "_den");
        }
        hien(chip);
        chip.setCloseIconContentDescription(chip.getContext().getString(R.string.bo_loc_ngay));
        chip.setOnClickListener(v -> nghe(mo(fm), chip, khiDoi));
        chip.setOnCloseIconClickListener(v -> {
            tu = null;
            den = null;
            hien(chip);
            khiDoi.run();
        });
        // A picker left open across a rotation comes back without its listener.
        nghe(fm.findFragmentByTag(TAG), chip, khiDoi);
    }

    void luu(Bundle outState) {
        outState.putString(TAG + "_tu", tu);
        outState.putString(TAG + "_den", den);
    }

    void dat(String tu, String den) {
        this.tu = tu;
        this.den = den;
    }

    /** Whether a backend timestamp (UTC) falls inside the picked days on this device's calendar. */
    boolean khop(String thoiGianServer) {
        if (tu == null) {
            return true;
        }
        if (thoiGianServer == null || thoiGianServer.length() < 19) {
            return false;
        }
        try {
            Date luc = dinhDang("yyyy-MM-dd'T'HH:mm:ss", UTC).parse(thoiGianServer.substring(0, 19));
            String ngay = dinhDang("yyyy-MM-dd", TimeZone.getDefault()).format(luc);
            return ngay.compareTo(tu) >= 0 && ngay.compareTo(den) <= 0;
        } catch (ParseException e) {
            return false;
        }
    }

    private MaterialDatePicker<Pair<Long, Long>> mo(FragmentManager fm) {
        MaterialDatePicker.Builder<Pair<Long, Long>> builder = MaterialDatePicker.Builder.dateRangePicker()
                .setTitleText(R.string.loc_theo_ngay)
                .setCalendarConstraints(new CalendarConstraints.Builder()
                        .setValidator(DateValidatorPointBackward.now()).build());
        MaterialDatePicker<Pair<Long, Long>> picker = builder.build();
        picker.show(fm, TAG);
        return picker;
    }

    @SuppressWarnings("unchecked") // only mo() shows a fragment under TAG
    private void nghe(Object picker, Chip chip, Runnable khiDoi) {
        if (picker == null) {
            return;
        }
        ((MaterialDatePicker<Pair<Long, Long>>) picker).addOnPositiveButtonClickListener(khoang -> {
            // The picker works in UTC days, so format in UTC to keep the days that were tapped.
            SimpleDateFormat iso = dinhDang("yyyy-MM-dd", UTC);
            dat(iso.format(new Date(khoang.first)), iso.format(new Date(khoang.second)));
            hien(chip);
            khiDoi.run();
        });
    }

    private void hien(Chip chip) {
        chip.setText(tu == null ? chip.getContext().getString(R.string.moi_ngay)
                : tu.equals(den) ? Ui.hienNgay(tu)
                : chip.getContext().getString(R.string.khoang_ngay, Ui.hienNgay(tu), Ui.hienNgay(den)));
        chip.setCloseIconVisible(tu != null);
    }

    private static SimpleDateFormat dinhDang(String mau, TimeZone gio) {
        SimpleDateFormat format = new SimpleDateFormat(mau, Locale.US);
        format.setTimeZone(gio);
        return format;
    }
}
