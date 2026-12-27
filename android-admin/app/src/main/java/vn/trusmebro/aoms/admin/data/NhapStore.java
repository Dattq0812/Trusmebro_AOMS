package vn.trusmebro.aoms.admin.data;

import android.content.Context;
import android.content.SharedPreferences;

import com.google.gson.Gson;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

import vn.trusmebro.aoms.admin.model.ThongBao;

/**
 * Notifications written but not sent yet, newest first.
 * ponytail: kept on this phone only (the backend has no draft state), so another phone does not see them;
 * add a status column to thong_bao if several managers need to share drafts.
 */
public final class NhapStore {
    private final SharedPreferences prefs;
    /** Building and apartment ids differ per server, and a draft belongs to whoever wrote it. */
    private final String key;

    public NhapStore(Context context) {
        prefs = context.getApplicationContext().getSharedPreferences("thong_bao_nhap", Context.MODE_PRIVATE);
        key = MayChu.hienTai(context) + "|" + new Session(context).hoTen();
    }

    public List<ThongBao> danhSach() {
        String json = prefs.getString(key, null);
        return json == null ? new ArrayList<>()
                : new ArrayList<>(Arrays.asList(new Gson().fromJson(json, ThongBao[].class)));
    }

    /** Null when the draft was already sent or deleted. */
    public ThongBao tim(String maNhap) {
        for (ThongBao tb : danhSach()) {
            if (tb.maNhap.equals(maNhap)) {
                return tb;
            }
        }
        return null;
    }

    /** Adds the draft, or replaces the one with the same maNhap. */
    public void luu(ThongBao nhap) {
        List<ThongBao> rows = danhSachTru(nhap.maNhap);
        rows.add(0, nhap);
        ghi(rows);
    }

    public void xoa(String maNhap) {
        ghi(danhSachTru(maNhap));
    }

    private List<ThongBao> danhSachTru(String maNhap) {
        List<ThongBao> rows = danhSach();
        rows.removeIf(tb -> tb.maNhap.equals(maNhap));
        return rows;
    }

    private void ghi(List<ThongBao> rows) {
        prefs.edit().putString(key, new Gson().toJson(rows)).apply();
    }
}
