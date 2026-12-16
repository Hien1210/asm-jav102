package com.petcare.utils;

import org.junit.jupiter.api.Test;
import vn.payos.model.v2.paymentRequests.CreatePaymentLinkRequest;

import java.math.BigDecimal;
import java.time.Instant;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

class PayOSClientTest {

    @Test
    void defaultLinkTimeoutIsTenMinutes() {
        assertEquals(600L, PayOSClient.DEFAULT_LINK_TIMEOUT_SECONDS);
        assertTrue(PayOSClient.resolveLinkTimeoutSeconds() > 0L);
    }

    @Test
    void buildCreatePaymentLinkRequestIncludesExpiredAtTimestamp() {
        long expiredAt = Instant.now().getEpochSecond() + PayOSClient.DEFAULT_LINK_TIMEOUT_SECONDS;
        CreatePaymentLinkRequest req = PayOSClient.buildCreatePaymentLinkRequest(
                77L,
                new BigDecimal("150000"),
                "PetCare LH10",
                "http://localhost:8080/customer/thanh-toan",
                "http://localhost:8080/customer/thanh-toan",
                expiredAt);

        assertEquals(77L, req.getOrderCode());
        assertEquals(150000L, req.getAmount());
        assertEquals("PetCare LH10", req.getDescription());
        assertEquals(expiredAt, req.getExpiredAt());
    }
}
