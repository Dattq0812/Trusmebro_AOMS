package vn.trusmebro.aoms.admin.model;

import java.math.BigDecimal;

/** One apartment of GET /api/khoan-phi/:id/so-luong: the quantity a month's invoice will use. */
public class SoLuongPhi {
    public int canHoId;
    public String maCanHo;
    /** Null when the manager never entered one; the fee is then left off the invoice. */
    public BigDecimal soLuong;
    /** yyyy-MM the quantity was entered for; an earlier month is carried forward. */
    public String tuThang;
    /** This month's invoice already exists, so a new quantity will not change it. */
    public boolean daPhatHanh;
}
