package com.petcare.models;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

public record ReportInvoice(int id, LocalDate date, String customer, String pet, String status,
                            BigDecimal total, BigDecimal paid, BigDecimal pending, BigDecimal refunded,
                            List<Item> items) {
    public record Item(String name, String staff, long quantity, BigDecimal price, String note) {}

    public BigDecimal due() {
        return "CANCELLED".equals(status) || "NO_SHOW".equals(status) ? BigDecimal.ZERO
                : total.subtract(paid).subtract(pending).max(BigDecimal.ZERO);
    }

    public String paymentLabel() {
        if (refunded.signum() > 0) return refunded.compareTo(paid) >= 0 ? "Đã hoàn tiền" : "Hoàn một phần";
        if (pending.signum() > 0) return "Chờ xác nhận";
        if (paid.compareTo(total) >= 0) return "Đã thanh toán";
        if (paid.signum() > 0) return "Thanh toán một phần";
        return "Chưa thanh toán";
    }
}
