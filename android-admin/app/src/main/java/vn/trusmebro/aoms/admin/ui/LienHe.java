package vn.trusmebro.aoms.admin.ui;

import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.net.Uri;
import android.view.View;

import com.google.android.material.snackbar.Snackbar;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.databinding.ViewLienHeBinding;

/** "Gọi" and "Nhắn tin": open the phone's own app with the number filled in, so no permission is needed. */
final class LienHe {
    private LienHe() {
    }

    static void gan(ViewLienHeBinding b, String sdt) {
        boolean co = sdt != null && !sdt.trim().isEmpty();
        b.getRoot().setVisibility(co ? View.VISIBLE : View.GONE);
        b.btnGoi.setOnClickListener(co ? v -> mo(v, Intent.ACTION_DIAL, "tel", sdt.trim()) : null);
        b.btnNhanTin.setOnClickListener(co ? v -> mo(v, Intent.ACTION_SENDTO, "smsto", sdt.trim()) : null);
    }

    private static void mo(View view, String hanhDong, String kieu, String sdt) {
        try {
            view.getContext().startActivity(new Intent(hanhDong, Uri.fromParts(kieu, sdt, null)));
        } catch (ActivityNotFoundException e) { // a tablet without a phone or messaging app
            Snackbar.make(view, view.getContext().getString(R.string.khong_co_app_goi, sdt), Snackbar.LENGTH_LONG).show();
        }
    }
}
