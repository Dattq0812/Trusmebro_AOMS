package vn.trusmebro.aoms.admin.model;

import static org.junit.Assert.assertEquals;

import org.junit.Test;

import java.math.BigDecimal;
import java.util.Arrays;
import java.util.Map;

public class ToaNhaTest {
    private static CanHo canHo(int toaNhaId, Integer tang) {
        CanHo canHo = new CanHo(1, toaNhaId, "X", "Tòa " + toaNhaId, BigDecimal.TEN);
        canHo.tang = tang;
        return canHo;
    }

    @Test
    public void demCanVaTangKhacNhauCuaTungToa() {
        Map<Integer, ToaNha> toaNha = ToaNha.tuCanHo(Arrays.asList(canHo(1, 2), canHo(2, null), canHo(1, 2), canHo(1, 3)));
        assertEquals(3, toaNha.get(1).soCanHo);
        assertEquals(2, toaNha.get(1).soTang);
        assertEquals(1, toaNha.get(2).soCanHo);
        assertEquals(0, toaNha.get(2).soTang);
    }
}
