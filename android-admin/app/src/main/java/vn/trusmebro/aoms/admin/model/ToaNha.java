package vn.trusmebro.aoms.admin.model;

import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/** GET /api/toa-nha row. */
public class ToaNha {
    public int id;
    public String ten;
    public String diaChi;
    public int soCanHo;
    /** Different floors among its apartments; 0 when no apartment has a floor yet. */
    public int soTang;

    /** Name to id in list order, for the building dropdowns. */
    public static Map<String, Integer> theoTen(List<ToaNha> toaNha) {
        Map<String, Integer> result = new LinkedHashMap<>();
        for (ToaNha item : toaNha) {
            result.put(item.ten, item.id);
        }
        return result;
    }

    /** The buildings seen in an apartment list, for a server without /api/toa-nha. */
    public static Map<Integer, ToaNha> tuCanHo(List<CanHo> canHo) {
        Map<Integer, ToaNha> result = new LinkedHashMap<>();
        Map<Integer, Set<Integer>> tang = new LinkedHashMap<>();
        for (CanHo item : canHo) {
            ToaNha toaNha = result.get(item.toaNhaId);
            if (toaNha == null) {
                toaNha = new ToaNha();
                toaNha.id = item.toaNhaId;
                toaNha.ten = item.tenToaNha;
                result.put(item.toaNhaId, toaNha);
                tang.put(item.toaNhaId, new HashSet<>());
            }
            toaNha.soCanHo++;
            if (item.tang != null) {
                tang.get(item.toaNhaId).add(item.tang);
            }
            toaNha.soTang = tang.get(item.toaNhaId).size();
        }
        return result;
    }
}
