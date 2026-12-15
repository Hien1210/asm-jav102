package com.petcare.utils;

import org.junit.jupiter.api.Test;

import javax.imageio.ImageIO;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.util.Base64;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

class QrCodeUtilTest {

    @Test
    void toPngDataUriGeneratesValidPngForVietQrPayload() throws Exception {
        String sampleQr = "00020101021238570010A000000727012700069704220113VQRQA123456780208QRIBFTTA530370454061500005802VN62160812PetCare LH106304ABCD";
        String uri = QrCodeUtil.toPngDataUri(sampleQr, 240);

        assertTrue(uri.startsWith("data:image/png;base64,"));
        byte[] bytes = Base64.getDecoder().decode(uri.substring("data:image/png;base64,".length()));
        BufferedImage img = ImageIO.read(new ByteArrayInputStream(bytes));
        assertNotNull(img);
        assertEquals(240, img.getWidth());
        assertEquals(240, img.getHeight());
    }

    @Test
    void toPngDataUriReturnsEmptyForBlankInput() throws Exception {
        assertEquals("", QrCodeUtil.toPngDataUri(null, 240));
        assertEquals("", QrCodeUtil.toPngDataUri("   ", 240));
    }
}
