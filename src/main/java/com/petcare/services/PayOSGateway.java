package com.petcare.services;

import java.io.IOException;
import java.math.BigDecimal;

/**
 * Seam between PaymentService and the PayOS payment gateway, mirroring how
 * PaymentDAO is mocked in PaymentServiceTest. The production implementation
 * is PayOSClient; tests substitute a Proxy-based fake.
 */
public interface PayOSGateway {
    PaymentLinkResult createPaymentLink(long orderCode, BigDecimal amount, String description,
                                         String returnUrl, String cancelUrl) throws IOException;

    String getPaymentStatus(long orderCode, BigDecimal expectedAmount) throws IOException;

    /**
     * Best-effort: cancels the PayOS checkout link itself so it can no longer be paid. Never
     * throws a checked exception — implementations swallow and log their own failures, matching
     * how {@code CloudinaryUtil.deleteByUrl} treats a cleanup side effect that must never block
     * the caller's primary operation.
     */
    void cancel(long orderCode);

    record PaymentLinkResult(
            String checkoutUrl,
            long orderCode,
            String qrCode,
            String bin,
            String accountNumber,
            String accountName,
            long amount,
            String description,
            long expiredAt
    ) {
        public PaymentLinkResult(String checkoutUrl, long orderCode) {
            this(checkoutUrl, orderCode, null, null, null, null, 0L, null, 0L);
        }
    }
}
