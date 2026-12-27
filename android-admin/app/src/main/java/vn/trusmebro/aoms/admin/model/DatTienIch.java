package vn.trusmebro.aoms.admin.model;

/** A resident's facility booking (GET /api/dat-tien-ich). */
public class DatTienIch {
    public int tienIchId;
    public String tenTienIch;
    /** Start of the booked slot. */
    public String batDau;
    /** Places booked. */
    public int soLuong;
}
