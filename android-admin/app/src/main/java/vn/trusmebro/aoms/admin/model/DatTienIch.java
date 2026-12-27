package vn.trusmebro.aoms.admin.model;

/** A resident's facility booking (GET /api/dat-tien-ich). */
public class DatTienIch {
    public int id;
    public String hoTen;
    public String maCanHo;
    public int tienIchId;
    public String tenTienIch;
    /** Start of the booked slot. */
    public String batDau;
    public String ketThuc;
    /** Places booked. */
    public int soLuong;
}
