package com.petcare.controllers;

import com.petcare.daos.PaymentDAO;
import com.petcare.models.AppointmentBalance;
import com.petcare.models.Payments;
import com.petcare.services.*;
import org.junit.jupiter.api.Test;
import java.io.IOException;
import java.lang.reflect.Proxy;
import java.math.BigDecimal;
import java.util.List;
import static org.junit.jupiter.api.Assertions.*;

class CounterQrServletTest {
    private final CounterQrServlet.Checkout checkout = new CounterQrServlet.Checkout(7, 42);
    private final BigDecimal amount = new BigDecimal("150000");
    private final WalkInBookingService bookings = new WalkInBookingService() {
        @Override public BigDecimal findRemaining(int customer, int appointment) {
            assertEquals(7, customer);
            assertEquals(42, appointment);
            return amount;
        }
    };
    private int orders, confirmations;
    private Payments row;
    private String remote = "PENDING";
    private final PaymentDAO dao = (PaymentDAO) Proxy.newProxyInstance(getClass().getClassLoader(),
        new Class[]{PaymentDAO.class}, (proxy, method, args) -> switch (method.getName()) {
            case "findPayableAppointments" -> List.of(new AppointmentBalance(
                    42, "SERVICE", "CONFIRMED", amount, BigDecimal.ZERO, null));
            case "recordPayment" -> {
                assertEquals(42, args[0]);
                assertEquals(amount, args[1]);
                assertEquals("ONLINE", args[2]);
                row = new Payments();
                row.setPaymentId(++orders);
                row.setAppointmentId(42);
                row.setAmount(amount);
                row.setMethod("ONLINE");
                row.setStatus("PENDING");
                yield orders;
            }
            case "findByIdForCustomer" -> {
                assertEquals(orders, args[0]);
                assertEquals(7, args[1]);
                yield row;
            }
            case "setStatus" -> {
                if ("PAID".equals(args[1])) confirmations++;
                row.setStatus((String) args[1]);
                yield null;
            }
            default -> throw new AssertionError(method);
        });
    private final PaymentService service = new PaymentService(dao, new PayOSGateway() {
        public PaymentLinkResult createPaymentLink(long code, BigDecimal total, String description,
                                                    String returnUrl, String cancelUrl) {
            assertEquals(orders, code);
            assertEquals(amount, total);
            return new PaymentLinkResult("https://example.test", code);
        }
        public String getPaymentStatus(long code, java.math.BigDecimal expectedAmount) throws IOException {
            assertEquals(orders, code);
            if (remote == null) throw new IOException();
            return remote;
        }
        public void cancel(long code) {}
    });

    @Test void refreshAndNetworkFailureNeverSettleOrDuplicate() throws Exception {
        assertEquals("PENDING", checkout.prepare(service, bookings, "url", false));
        assertEquals("PENDING", checkout.prepare(service, bookings, "url", true));
        assertEquals(1, orders);
        remote = null;
        assertThrows(IOException.class, () -> checkout.status(service));
        assertEquals(0, confirmations);
        remote = "PAID";
        assertEquals("PAID", checkout.status(service));
        assertEquals("PAID", checkout.prepare(service, bookings, "url", true));
        assertEquals(1, confirmations);
        assertEquals(1, orders);
    }

    @Test void retryAfterExpirationUsesSameAppointmentAndNewOrder() throws Exception {
        checkout.prepare(service, bookings, "url", false);
        remote = "EXPIRED";
        assertEquals("EXPIRED", checkout.status(service));
        assertEquals("CLOSED", checkout.prepare(service, bookings, "url", false));
        assertEquals(1, orders);
        assertEquals("PENDING", checkout.prepare(service, bookings, "url", true));
        assertEquals(2, orders);
        assertEquals(0, confirmations);
    }
}
