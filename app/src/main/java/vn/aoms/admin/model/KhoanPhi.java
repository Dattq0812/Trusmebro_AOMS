package vn.aoms.admin.model;

import org.json.JSONException;
import org.json.JSONObject;

import java.math.BigDecimal;

/** Mirrors table khoan_phi: each fee belongs to one building; cachTinh is THEO_M2, CO_DINH or THEO_SO_LUONG. */
public final class KhoanPhi {
    public static final String THEO_M2 = "THEO_M2";
    public static final String CO_DINH = "CO_DINH";
    public static final String THEO_SO_LUONG = "THEO_SO_LUONG";

    public final int id;
    public final int toaNhaId;
    public final String tenToaNha;
    public final String ten;
    public final String cachTinh;
    public final BigDecimal donGia;

    public KhoanPhi(int id, int toaNhaId, String tenToaNha, String ten, String cachTinh, BigDecimal donGia) {
        this.id = id;
        this.toaNhaId = toaNhaId;
        this.tenToaNha = tenToaNha;
        this.ten = ten;
        this.cachTinh = cachTinh;
        this.donGia = donGia;
    }

    /** Parses one item of GET /api/khoan-phi; donGia is NUMERIC so it may arrive as a string. */
    public static KhoanPhi fromJson(JSONObject json) throws JSONException {
        return new KhoanPhi(
                json.getInt("id"),
                json.getInt("toaNhaId"),
                json.optString("tenToaNha", ""),
                json.getString("ten"),
                json.getString("cachTinh"),
                new BigDecimal(json.get("donGia").toString()));
    }
}
