package vn.trusmebro.aoms.admin.model;

import java.util.ArrayList;
import java.util.List;

/** GET /api/tien-ich: a shared facility with its upcoming time slots (backend Phase 5). */
public class TienIch {
    public int id;
    public int toaNhaId;
    public String ten;
    public String moTa;
    public int sucChua;
    public boolean dangHoatDong;
    public List<KhungGio> khungGio = new ArrayList<>();

    public static class KhungGio {
        public int id;
        /** ISO timestamps in UTC. */
        public String batDau;
        public String ketThuc;
        public int sucChua;
        public int daDat;
        public int conTrong;
    }
}
