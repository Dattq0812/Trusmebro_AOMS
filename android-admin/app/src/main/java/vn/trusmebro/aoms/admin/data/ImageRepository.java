package vn.trusmebro.aoms.admin.data;

import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Matrix;
import android.media.ExifInterface;

import java.io.ByteArrayInputStream;
import java.io.IOException;

import okhttp3.ResponseBody;

/** Incident photos and transfer receipts: the backend streams them only to people allowed to see them. */
public final class ImageRepository {
    /** Longest side kept in memory; enough to read a receipt on a tablet. */
    private static final int CANH_TOI_DA = 2048;

    private ImageRepository() {
    }

    /** path: as sent by the backend, e.g. "/api/su-co/5/anh". */
    public static Bitmap tai(Context context, String path) throws Exception {
        if (!path.startsWith("/api/")) {
            throw new IOException("Đường dẫn ảnh không hợp lệ"); // never send the login token to another host
        }
        byte[] bytes;
        try (ResponseBody body = ApiClient.goi(context.getApplicationContext(), ApiClient.get(context.getApplicationContext()).anh(path))) {
            bytes = body.bytes();
        }
        BitmapFactory.Options options = new BitmapFactory.Options();
        options.inJustDecodeBounds = true;
        BitmapFactory.decodeByteArray(bytes, 0, bytes.length, options);
        options.inSampleSize = tiLe(options.outWidth, options.outHeight);
        options.inJustDecodeBounds = false;
        Bitmap bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.length, options);
        if (bitmap == null) {
            throw new IOException("Không đọc được ảnh");
        }
        return xoay(bitmap, bytes);
    }

    /** Power of two that brings the longest side to CANH_TOI_DA or less. */
    static int tiLe(int rong, int cao) {
        int tiLe = 1;
        while (Math.max(rong, cao) / tiLe > CANH_TOI_DA) {
            tiLe *= 2;
        }
        return tiLe;
    }

    /** Phone cameras save the photo sideways and note the rotation in EXIF, which BitmapFactory ignores. */
    private static Bitmap xoay(Bitmap bitmap, byte[] bytes) {
        int goc;
        try {
            int huong = new ExifInterface(new ByteArrayInputStream(bytes))
                    .getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL);
            goc = huong == ExifInterface.ORIENTATION_ROTATE_90 ? 90 : huong == ExifInterface.ORIENTATION_ROTATE_180 ? 180
                    : huong == ExifInterface.ORIENTATION_ROTATE_270 ? 270 : 0;
        } catch (IOException e) {
            goc = 0; // PNG or WebP without EXIF
        }
        if (goc == 0) {
            return bitmap;
        }
        Matrix matrix = new Matrix();
        matrix.postRotate(goc);
        return Bitmap.createBitmap(bitmap, 0, 0, bitmap.getWidth(), bitmap.getHeight(), matrix, true);
    }
}
