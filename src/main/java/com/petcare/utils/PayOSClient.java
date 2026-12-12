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

/**
 * Production PayOSGateway backed by the vn.payos:payos-java SDK. Credentials
 * are read once from ConfigUtil ("payos.client.id" / "payos.api.key" /
 * "payos.checksum.key", or env PAYOS_CLIENT_ID / PAYOS_API_KEY / PAYOS_CHECKSUM_KEY).
 */
public final class PayOSClient implements PayOSGateway {

    private static final Logger LOGGER = LoggerFactory.getLogger(PayOSClient.class);

    private final PayOS payOS;

    public PayOSClient() {
        this.payOS = buildFromConfig();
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

    private static boolean isMissing(String value) {
        return value.isEmpty() || "CHANGE_ME".equalsIgnoreCase(value);
    }

    @Override
    public PaymentLinkResult createPaymentLink(long orderCode, BigDecimal amount, String description,
                                                String returnUrl, String cancelUrl) throws IOException {
        try {
            CreatePaymentLinkRequest request = CreatePaymentLinkRequest.builder()
                    .orderCode(orderCode)
                    .amount(amount.longValueExact())
                    .description(description)
                    .returnUrl(returnUrl)
                    .cancelUrl(cancelUrl)
                    .build();
            CreatePaymentLinkResponse result = payOS.paymentRequests().create(request);
            return new PaymentLinkResult(result.getCheckoutUrl(), orderCode);
        } catch (Exception e) {
            LOGGER.warn("PayOS createPaymentLink thất bại orderCode={}: {}", orderCode, e.getMessage());
            throw new IOException("Không thể tạo liên kết thanh toán PayOS. Vui lòng thử lại.", e);
        }
    }

    @Override
    public String getPaymentStatus(long orderCode) throws IOException {
        try {
            PaymentLink info = payOS.paymentRequests().get(orderCode);
            return info.getStatus().getValue();
        } catch (Exception e) {
            LOGGER.warn("PayOS getPaymentStatus thất bại orderCode={}: {}", orderCode, e.getMessage());
            throw new IOException("Không thể kiểm tra trạng thái thanh toán PayOS. Vui lòng thử lại.", e);
        }
    }
}
