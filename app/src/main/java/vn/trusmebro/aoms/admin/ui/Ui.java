package vn.trusmebro.aoms.admin.ui;

import android.view.View;

import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;

import java.math.BigDecimal;
import java.text.NumberFormat;
import java.util.Locale;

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
}
