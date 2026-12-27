package vn.trusmebro.aoms.admin.ui;

import android.app.Dialog;
import android.content.Context;
import android.graphics.Bitmap;
import android.widget.ImageView;

import vn.trusmebro.aoms.admin.R;

/** A photo on the whole screen; tap or Back closes it. */
final class ImageDialog {
    private ImageDialog() {
    }

    static void mo(Context context, Bitmap anh, String moTa) {
        Dialog dialog = new Dialog(context, android.R.style.Theme_Black_NoTitleBar_Fullscreen);
        ImageView view = new ImageView(context);
        view.setImageBitmap(anh);
        view.setScaleType(ImageView.ScaleType.FIT_CENTER);
        view.setContentDescription(context.getString(R.string.anh_cham_de_dong, moTa));
        view.setOnClickListener(v -> dialog.dismiss());
        dialog.setContentView(view);
        dialog.show();
    }
}
