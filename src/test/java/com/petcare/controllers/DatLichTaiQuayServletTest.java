package com.petcare.controllers;

import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;

class DatLichTaiQuayServletTest {
    @Test void counterAndProfileStartWithoutOnlinePaymentSetup() {
        assertDoesNotThrow(() -> {
            new DatLichTaiQuayServlet();
            new ProfileServlet();
        });
    }
}
