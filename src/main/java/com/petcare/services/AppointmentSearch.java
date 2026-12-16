package com.petcare.services;

import com.petcare.utils.PublicIds;

import com.petcare.models.Appointments;
import java.math.BigDecimal;
import java.text.Normalizer;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.util.Locale;

public record AppointmentSearch(String status, String type, String query, String payment,
                                LocalDate from, LocalDate to, BigDecimal min, BigDecimal max) {
    public static AppointmentSearch parse(String status, String type, String query, String payment,
                                          String from, String to, String min, String max) {
        try {
            return new AppointmentSearch(status, type, normalize(query), payment,
                    from.isBlank() ? null : LocalDate.parse(from),
                    to.isBlank() ? null : LocalDate.parse(to), amount(min), amount(max));
        } catch (DateTimeParseException e) {
            throw new IllegalArgumentException("Ngày đặt lịch không hợp lệ.");
        }
    }

    public AppointmentSearch {
        if (from != null && to != null && from.isAfter(to)) {
            throw new IllegalArgumentException("Ngày bắt đầu phải trước hoặc bằng ngày kết thúc.");
        }
        if (min != null && max != null && min.compareTo(max) > 0) {
            throw new IllegalArgumentException("Số tiền tối thiểu không được lớn hơn số tiền tối đa.");
        }
    }

    private static BigDecimal amount(String value) {
        if (value.isBlank()) return null;
        if (!value.matches("[0-9]{1,18}")) {
            throw new IllegalArgumentException("Nhập số tiền bằng đồng, từ 0 đến 18 chữ số, không dùng dấu phân cách.");
        }
        return new BigDecimal(value);
    }

    private static String normalize(String value) {
        if (value == null) return "";
        return Normalizer.normalize(value.strip().toLowerCase(Locale.ROOT), Normalizer.Form.NFD)
                .replaceAll("\\p{M}+", "").replace('đ', 'd');
    }

    public boolean matches(Appointments a) {
        if (!"ALL".equalsIgnoreCase(status) && !status.equalsIgnoreCase(a.getStatus())) return false;
        if (!"ALL".equalsIgnoreCase(type) && !type.equalsIgnoreCase(a.getAppointmentType())) return false;
        if (min != null && a.getTotalAmount().compareTo(min) < 0) return false;
        if (max != null && a.getTotalAmount().compareTo(max) > 0) return false;
        if (from != null || to != null) {
            if (a.getCreatedAt() == null) return false;
            LocalDate date = a.getCreatedAt().toLocalDate();
            if (from != null && date.isBefore(from) || to != null && date.isAfter(to)) return false;
        }
        boolean paymentMatches = switch (payment) {
            case "DUE" -> a.isPayable();
            case "PENDING" -> a.getPendingAmount().signum() > 0;
            case "PAID" -> a.getPaidAmount().signum() > 0 && a.getPendingAmount().signum() == 0
                    && a.getPaidAmount().subtract(a.getRefundedAmount()).compareTo(a.getTotalAmount()) >= 0;
            case "REFUND" -> a.getRefundedAmount().signum() > 0;
            default -> true;
        };
        return paymentMatches && matchesText(a);
    }

    private boolean matchesText(Appointments a) {
        if (query.isEmpty() || a.getAppointmentId().toString().equals(PublicIds.lookup("appointment",query.replaceFirst("^#","")))) return true;
        if (normalize(a.getPetName()).contains(query) || normalize(a.getComboName()).contains(query)) return true;
        var room = a.getBoardingDetail();
        if (room != null && (normalize(room.getRoomCode()).contains(query)
                || normalize(room.getRoomType()).contains(query))) return true;
        return a.getServiceLines().stream().anyMatch(line -> normalize(line.getServiceName()).contains(query)
                || normalize(line.getStaffName()).contains(query));
    }
}
