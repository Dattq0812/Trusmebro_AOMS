package vn.trusmebro.aoms.admin.data;

import static org.junit.Assert.assertEquals;

import org.junit.Test;

public class ImageRepositoryTest {
    @Test
    public void thuNhoAnhQuaLon() {
        assertEquals(1, ImageRepository.tiLe(2048, 1536));
        assertEquals(2, ImageRepository.tiLe(4000, 3000));
        assertEquals(4, ImageRepository.tiLe(3000, 8000));
    }
}
