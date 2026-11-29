package vn.trusmebro.aoms.admin.model;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;

/** GET /api/can-ho(/:id). Gson maps NUMERIC strings such as "75.50" straight into BigDecimal. */
public class CanHo {
    public int id;
    public int toaNhaId;
    public String tenToaNha;
    public String maCanHo;
    public BigDecimal dienTich;
    /** Only filled by GET /api/can-ho/:id (currently active residents). */
    public List<CuDan> cuDan = new ArrayList<>();

    public CanHo() {
    }

    public CanHo(int id, int toaNhaId, String maCanHo, String tenToaNha, BigDecimal dienTich) {
        this.id = id;
        this.toaNhaId = toaNhaId;
        this.maCanHo = maCanHo;
        this.tenToaNha = tenToaNha;
        this.dienTich = dienTich;
    }

    public static class CuDan {
        public int id;
        public String email;
        public String hoTen;
        public String sdt;
        /** CHU_SO_HUU or NGUOI_THUE */
        public String vaiTroCuDan;
        public String batDau;
        public String ketThuc;
    }
}
