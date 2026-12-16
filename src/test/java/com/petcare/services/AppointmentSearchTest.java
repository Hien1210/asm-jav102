package com.petcare.services;

import com.petcare.models.Appointments;
import java.math.BigDecimal;
import java.time.LocalDateTime;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;

class AppointmentSearchTest {
    private final Appointments a = new Appointments();

    AppointmentSearchTest() {
        a.setAppointmentId(123);
        a.setPetName("Đậu Đỏ");
        a.setStatus("CONFIRMED");
        a.setAppointmentType("SERVICE");
        a.setCreatedAt(LocalDateTime.parse("2026-12-12T23:59:59"));
        a.setTotalAmount(BigDecimal.TEN);
    }

    private boolean matches(String query, String payment) {
        return AppointmentSearch.parse("CONFIRMED", "SERVICE", query, payment,
                "2026-12-12", "2026-12-12", "10", "10").matches(a);
    }

    @Test void combinesFiltersWithInclusiveBounds() {
        assertTrue(matches("DAU do", "DUE"));
        assertFalse(matches("#123", "ALL"));
        assertTrue(matches("#" + com.petcare.utils.PublicIds.code("appointment",123), "ALL"));
        assertFalse(matches("#12", "ALL"));
        assertFalse(matches("mèo", "ALL"));
        assertFalse(AppointmentSearch.parse("ALL","BOARDING","","ALL","","","","").matches(a));
        assertFalse(AppointmentSearch.parse("ALL","ALL","","ALL","","2026-12-11","","").matches(a));
    }

    @Test void distinguishesPendingPaidAndRefunded() {
        a.setPendingAmount(BigDecimal.TEN);
        assertTrue(matches("", "PENDING"));
        assertFalse(matches("", "PAID"));
        assertFalse(matches("", "DUE"));
        a.setPendingAmount(BigDecimal.ZERO);
        a.setPaidAmount(BigDecimal.TEN);
        assertTrue(matches("", "PAID"));
        a.setRefundedAmount(BigDecimal.ONE);
        assertTrue(matches("", "REFUND"));
        assertFalse(matches("", "PAID"));
    }

    @Test void rejectsInvalidRanges() {
        assertThrows(IllegalArgumentException.class, () ->
                AppointmentSearch.parse("ALL","ALL","","ALL","2026-12-13","2026-12-12","",""));
        assertThrows(IllegalArgumentException.class, () ->
                AppointmentSearch.parse("ALL","ALL","","ALL","","","11","10"));
        assertThrows(IllegalArgumentException.class, () ->
                AppointmentSearch.parse("ALL","ALL","","ALL","","","-1",""));
    }
}
