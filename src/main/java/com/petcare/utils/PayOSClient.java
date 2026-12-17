package com.petcare.utils;

import com.petcare.services.PayOSGateway;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import vn.payos.PayOS;
import vn.payos.model.v2.paymentRequests.CreatePaymentLinkRequest;
import vn.payos.model.v2.paymentRequests.CreatePaymentLinkResponse;
import vn.payos.model.v2.paymentRequests.PaymentLink;

import java.io.IOException;
import java.math.BigDecimal;
import java.time.Instant;

/**
 * Production PayOSGateway backed by the vn.payos:payos-java SDK. Credentials
 * are read once from ConfigUtil ("payos.client.id" / "payos.api.key" /
 * "payos.checksum.key", or env PAYOS_CLIENT_ID / PAYOS_API_KEY / PAYOS_CHECKSUM_KEY).
 */
public final class PayOSClient implements PayOSGateway {

    private static final Logger LOGGER = LoggerFactory.getLogger(PayOSClient.class);
    public static final long DEFAULT_LINK_TIMEOUT_SECONDS = 600L;

    private PayOS payOS;

    // Defer SDK validation/creation so cash and counter flows work even if PayOS keys are absent.
    private synchronized PayOS client() {
        if (payOS == null) {
            payOS = buildFromConfig();
        }
        return payOS;
    }

    public static boolean isConfigured() {
        return !isMissing(ConfigUtil.get("payos.client.id", "PAYOS_CLIENT_ID", "").trim())
                && !isMissing(ConfigUtil.get("payos.api.key", "PAYOS_API_KEY", "").trim())
                && !isMissing(ConfigUtil.get("payos.checksum.key", "PAYOS_CHECKSUM_KEY", "").trim());
    }

    public static long resolveLinkTimeoutSeconds() {
        String raw = ConfigUtil.get("payos.link.timeout.seconds", "PAYOS_LINK_TIMEOUT_SECONDS",
                String.valueOf(DEFAULT_LINK_TIMEOUT_SECONDS));
        if (raw == null || raw.isBlank()) {
            return DEFAULT_LINK_TIMEOUT_SECONDS;
        }
        try {
            long seconds = Long.parseLong(raw.trim());
            return seconds > 0 ? seconds : DEFAULT_LINK_TIMEOUT_SECONDS;
        } catch (NumberFormatException e) {
            return DEFAULT_LINK_TIMEOUT_SECONDS;
        }
    }

    static CreatePaymentLinkRequest buildCreatePaymentLinkRequest(long orderCode, BigDecimal amount,
                                                                    String description, String returnUrl,
                                                                    String cancelUrl, long expiredAtEpochSeconds) {
        return CreatePaymentLinkRequest.builder()
                .orderCode(orderCode)
                .amount(amount.longValueExact())
                .description(description)
                .returnUrl(returnUrl)
                .cancelUrl(cancelUrl)
                .expiredAt(expiredAtEpochSeconds)
                .build();
    }

    public static boolean isConfigured() {
        return !isMissing(ConfigUtil.get("payos.client.id", "PAYOS_CLIENT_ID", "").trim())
                && !isMissing(ConfigUtil.get("payos.api.key", "PAYOS_API_KEY", "").trim())
                && !isMissing(ConfigUtil.get("payos.checksum.key", "PAYOS_CHECKSUM_KEY", "").trim());
    }

    private static PayOS buildFromConfig() {
        String clientId = ConfigUtil.get("payos.client.id", "PAYOS_CLIENT_ID", "").trim();
        String apiKey = ConfigUtil.get("payos.api.key", "PAYOS_API_KEY", "").trim();
        String checksumKey = ConfigUtil.get("payos.checksum.key", "PAYOS_CHECKSUM_KEY", "").trim();
        if (isMissing(clientId) || isMissing(apiKey) || isMissing(checksumKey)) {
            throw new IllegalStateException(
                    "PayOS chưa được cấu hình. Vui lòng thiết lập payos.client.id / payos.api.key / "
                            + "payos.checksum.key trong application-local.properties.");
        }
        return new PayOS(clientId, apiKey, checksumKey);
    }

    static void verifyPaid(BigDecimal expected, Long amount, Long received, Long remaining) throws IOException {
        if (expected == null || expected.signum() <= 0 || amount == null || received == null
                || expected.compareTo(BigDecimal.valueOf(amount)) != 0 || !amount.equals(received)
                || !Long.valueOf(0).equals(remaining))
            throw new IOException("Số tiền PayOS không khớp. Vui lòng đối soát.");
    }

    private static boolean isMissing(String value) {
        return value.isEmpty() || "CHANGE_ME".equalsIgnoreCase(value);
    }

    @Override
    public PaymentLinkResult createPaymentLink(long orderCode, BigDecimal amount, String description,
                                                String returnUrl, String cancelUrl) throws IOException {
        try {
            long expiredAt = Instant.now().getEpochSecond() + resolveLinkTimeoutSeconds();
            CreatePaymentLinkRequest request = buildCreatePaymentLinkRequest(
                    Long.parseLong(PublicIds.code("payos",orderCode)), amount, description, returnUrl, cancelUrl, expiredAt);
            CreatePaymentLinkResponse result = client().paymentRequests().create(request);
            long effectiveExpiredAt = result.getExpiredAt() != null && result.getExpiredAt() > 0
                    ? result.getExpiredAt()
                    : expiredAt;
            long effectiveAmount = result.getAmount() != null ? result.getAmount() : amount.longValueExact();
            String effectiveDescription = result.getDescription() != null ? result.getDescription() : description;
            return new PaymentLinkResult(
                    result.getCheckoutUrl(),
                    orderCode,
                    result.getQrCode(),
                    result.getBin(),
                    result.getAccountNumber(),
                    result.getAccountName(),
                    effectiveAmount,
                    effectiveDescription,
                    effectiveExpiredAt);
        } catch (Exception e) {
            LOGGER.warn("PayOS createPaymentLink thất bại orderCode={}: {}", orderCode, e.getMessage());
            throw new IOException("Không thể tạo liên kết thanh toán PayOS. Vui lòng thử lại.", e);
        }
    }

    static void verifyPaid(BigDecimal expected, Long amount, Long received, Long remaining) throws IOException {
        if (expected == null || expected.signum() <= 0 || amount == null || received == null
                || expected.compareTo(BigDecimal.valueOf(amount)) != 0 || !amount.equals(received)
                || !Long.valueOf(0).equals(remaining)) {
            throw new IOException("Số tiền PayOS không khớp. Vui lòng đối soát.");
        }
    }

    @Override
    public String getPaymentStatus(long orderCode, BigDecimal expectedAmount) throws IOException {
        try {
            long expectedOrder = PublicIds.gatewayOrder(orderCode);
            PaymentLink info = client().paymentRequests().get(expectedOrder);
            if (!Long.valueOf(expectedOrder).equals(info.getOrderCode()))
                throw new IOException("Sai mã đơn PayOS.");
            if ("PAID".equals(info.getStatus().getValue()))
                verifyPaid(expectedAmount, info.getAmount(), info.getAmountPaid(), info.getAmountRemaining());
            return info.getStatus().getValue();
        } catch (Exception e) {
            LOGGER.warn("PayOS getPaymentStatus thất bại orderCode={}: {}", orderCode, e.getMessage());
            throw new IOException("Không thể kiểm tra trạng thái thanh toán PayOS. Vui lòng thử lại.", e);
        }
    }

    /**
     * Best-effort: asks PayOS to cancel the checkout link so it can no longer be paid. Swallows
     * and logs any failure (e.g. the link is already PAID, already CANCELLED, or PayOS is
     * unreachable) — the caller's own cancellation must never be blocked by this cleanup step.
     */
    @Override
    public void cancel(long orderCode) {
        try {
            client().paymentRequests().cancel(PublicIds.gatewayOrder(orderCode));
        } catch (Exception e) {
            LOGGER.warn("PayOS cancel thất bại orderCode={}: {}", orderCode, e.getMessage());
        }
    }
}
