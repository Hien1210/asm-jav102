package com.petcare.services;

import com.petcare.daos.PaymentDAO;
import com.petcare.models.AppointmentBalance;
import com.petcare.models.Payments;
import org.junit.jupiter.api.Test;

import java.io.IOException;
import java.lang.reflect.Proxy;
import java.math.BigDecimal;
import java.sql.Timestamp;
import java.util.List;
import java.util.UUID;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.concurrent.atomic.AtomicReference;

import static org.junit.jupiter.api.Assertions.*;

class PaymentServiceTest {

    @Test
    void rejectsOverpaymentAndInvalidMethod() {
        AppointmentBalance bal = new AppointmentBalance(
                10, "SERVICE", "PENDING",
                new BigDecimal("150000"), new BigDecimal("50000"), new Timestamp(System.currentTimeMillis()));
        PaymentDAO dao = (PaymentDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PaymentDAO.class},
                (p, m, a) -> "findPayableAppointments".equals(m.getName()) ? List.of(bal) : null);

        PaymentService service = new PaymentService(dao);
        assertThrows(IllegalArgumentException.class, () ->
                service.initiatePayment(1, 10, BigDecimal.ZERO, "ONLINE", UUID.randomUUID()));
        assertThrows(IllegalArgumentException.class, () ->
                service.initiatePayment(1, 10, new BigDecimal("50000"), "CRYPTO", UUID.randomUUID()));
        assertThrows(IllegalArgumentException.class, () ->
                service.initiatePayment(1, 10, new BigDecimal("120000"), "ONLINE", UUID.randomUUID()));
        assertThrows(IllegalArgumentException.class, () ->
                service.initiatePayment(1, 999, new BigDecimal("50000"), "ONLINE", UUID.randomUUID()));
    }

    @Test
    void onlinePaymentGeneratesTransactionRefAndCanBeConfirmed() throws Exception {
        AppointmentBalance bal = new AppointmentBalance(
                10, "SERVICE", "PENDING",
                new BigDecimal("150000"), BigDecimal.ZERO, new Timestamp(System.currentTimeMillis()));
        AtomicReference<String> capturedRef = new AtomicReference<>();
        AtomicReference<String> capturedStatus = new AtomicReference<>();

        Payments pendingOnline = new Payments();
        pendingOnline.setPaymentId(77);
        pendingOnline.setAppointmentId(10);
        pendingOnline.setAmount(new BigDecimal("150000"));
        pendingOnline.setMethod(Payments.METHOD_ONLINE);
        pendingOnline.setPaymentType(Payments.TYPE_CHARGE);
        pendingOnline.setStatus(Payments.STATUS_PENDING);

        PaymentDAO dao = (PaymentDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PaymentDAO.class},
                (p, m, a) -> switch (m.getName()) {
                    case "findPayableAppointments" -> List.of(bal);
                    case "recordPayment" -> {
                        capturedRef.set((String) a[4]);
                        yield 77;
                    }
                    case "findByIdForCustomer" -> pendingOnline;
                    case "setStatus" -> {
                        capturedStatus.set((String) a[1]);
                        yield null;
                    }
                    default -> null;
                });
        PayOSGateway gateway = (PayOSGateway) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PayOSGateway.class},
                (p, m, a) -> "PAID");

        PaymentService service = new PaymentService(dao, gateway);
        int pid = service.initiatePayment(1, 10, new BigDecimal("150000"), "ONLINE", UUID.randomUUID());
        assertEquals(77, pid);
        assertNotNull(capturedRef.get());
        assertTrue(capturedRef.get().startsWith("PC-ONL-" + com.petcare.utils.PublicIds.code("appointment",10) + "-"));

        Payments confirmed = service.confirmOnlinePayment(1, 77);
        assertEquals(Payments.STATUS_PAID, confirmed.getStatus());
        assertEquals(Payments.STATUS_PAID, capturedStatus.get());
    }

    @Test
    void customerCannotSelfConfirmCashPayment() {
        Payments pendingCash = new Payments();
        pendingCash.setPaymentId(88);
        pendingCash.setMethod(Payments.METHOD_CASH);
        pendingCash.setPaymentType(Payments.TYPE_CHARGE);
        pendingCash.setStatus(Payments.STATUS_PENDING);

        PaymentDAO dao = (PaymentDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PaymentDAO.class},
                (p, m, a) -> "findByIdForCustomer".equals(m.getName()) ? pendingCash : null);

        PaymentService service = new PaymentService(dao);
        assertThrows(IllegalArgumentException.class, () -> service.confirmOnlinePayment(1, 88));
    }

    @Test
    void customerCanCancelPendingPaymentButNotPaidPayment() throws Exception {
        AtomicReference<String> capturedStatus = new AtomicReference<>();

        Payments pendingCash = new Payments();
        pendingCash.setPaymentId(91);
        pendingCash.setAppointmentId(12);
        pendingCash.setMethod(Payments.METHOD_CASH);
        pendingCash.setPaymentType(Payments.TYPE_CHARGE);
        pendingCash.setStatus(Payments.STATUS_PENDING);

        Payments alreadyPaid = new Payments();
        alreadyPaid.setPaymentId(92);
        alreadyPaid.setMethod(Payments.METHOD_ONLINE);
        alreadyPaid.setPaymentType(Payments.TYPE_CHARGE);
        alreadyPaid.setStatus(Payments.STATUS_PAID);

        PaymentDAO dao = (PaymentDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PaymentDAO.class},
                (p, m, a) -> switch (m.getName()) {
                    case "findByIdForCustomer" -> {
                        int pid = (Integer) a[0];
                        yield pid == 91 ? pendingCash : (pid == 92 ? alreadyPaid : null);
                    }
                    case "setStatus" -> {
                        capturedStatus.set((String) a[1]);
                        yield null;
                    }
                    case "findPayableAppointments" -> List.of(
                            new AppointmentBalance(12, "SERVICE", "COMPLETED",
                                    new BigDecimal("200000"), new BigDecimal("200000"), new Timestamp(System.currentTimeMillis())),
                            new AppointmentBalance(13, "BOARDING", "CONFIRMED",
                                    new BigDecimal("500000"), new BigDecimal("100000"), new Timestamp(System.currentTimeMillis()))
                    );
                    case "findByCustomer" -> List.of(alreadyPaid);
                    default -> null;
                });

        PaymentService service = new PaymentService(dao);
        Payments cancelled = service.cancelPendingPayment(1, 91);
        assertEquals(Payments.STATUS_FAILED, cancelled.getStatus());
        assertEquals(Payments.STATUS_FAILED, capturedStatus.get());

        assertThrows(IllegalArgumentException.class, () -> service.cancelPendingPayment(1, 92));
        assertThrows(IllegalArgumentException.class, () -> service.cancelPendingPayment(1, 999));

        assertEquals(2, service.getAllAppointmentBalances(1).size());
        assertEquals(1, service.getPayableAppointments(1).size());
        assertEquals(1, service.getPaymentHistory(1).size());
    }

    @Test
    void createPayOSCheckoutUrlRoundsAmountAndReturnsCheckoutUrl() throws Exception {
        Payments pendingOnline = new Payments();
        pendingOnline.setPaymentId(77);
        pendingOnline.setAppointmentId(10);
        pendingOnline.setAmount(new BigDecimal("150000.50"));
        pendingOnline.setMethod(Payments.METHOD_ONLINE);
        pendingOnline.setPaymentType(Payments.TYPE_CHARGE);
        pendingOnline.setStatus(Payments.STATUS_PENDING);

        AtomicReference<BigDecimal> capturedAmount = new AtomicReference<>();
        AtomicReference<Long> capturedOrderCode = new AtomicReference<>();

        PaymentDAO dao = (PaymentDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PaymentDAO.class},
                (p, m, a) -> "findByIdForCustomer".equals(m.getName()) ? pendingOnline : null);
        PayOSGateway gateway = (PayOSGateway) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PayOSGateway.class},
                (p, m, a) -> {
                    if ("createPaymentLink".equals(m.getName())) {
                        capturedOrderCode.set((Long) a[0]);
                        capturedAmount.set((BigDecimal) a[1]);
                        return new PayOSGateway.PaymentLinkResult("https://pay.payos.vn/web/abc", (Long) a[0]);
                    }
                    return null;
                });

        PaymentService service = new PaymentService(dao, gateway);
        String checkoutUrl = service.createPayOSCheckoutUrl(1, 77, "https://x/return", "https://x/return");

        assertEquals("https://pay.payos.vn/web/abc", checkoutUrl);
        assertEquals(77L, capturedOrderCode.get());
        assertEquals(new BigDecimal("150001"), capturedAmount.get()); // HALF_UP rounding
    }

    @Test
    void createPayOSCheckoutUrlRejectsNonOnlineOrNonPending() {
        Payments cash = new Payments();
        cash.setPaymentId(1);
        cash.setMethod(Payments.METHOD_CASH);
        cash.setStatus(Payments.STATUS_PENDING);

        Payments alreadyPaid = new Payments();
        alreadyPaid.setPaymentId(2);
        alreadyPaid.setMethod(Payments.METHOD_ONLINE);
        alreadyPaid.setStatus(Payments.STATUS_PAID);

        PaymentDAO dao = (PaymentDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PaymentDAO.class},
                (p, m, a) -> {
                    int pid = (Integer) a[0];
                    if ("findByIdForCustomer".equals(m.getName())) {
                        return pid == 1 ? cash : (pid == 2 ? alreadyPaid : null);
                    }
                    return null;
                });
        PayOSGateway gateway = (PayOSGateway) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PayOSGateway.class}, (p, m, a) -> null);

        PaymentService service = new PaymentService(dao, gateway);
        assertThrows(IllegalArgumentException.class, () -> service.createPayOSCheckoutUrl(1, 1, "r", "c"));
        assertThrows(IllegalArgumentException.class, () -> service.createPayOSCheckoutUrl(1, 2, "r", "c"));
        assertThrows(IllegalArgumentException.class, () -> service.createPayOSCheckoutUrl(1, 999, "r", "c"));
    }

    @Test
    void createPayOSCheckoutUrlCancelsPendingChargeWhenPayOSFails() {
        Payments pendingOnline = new Payments();
        pendingOnline.setPaymentId(77);
        pendingOnline.setAmount(new BigDecimal("150000"));
        pendingOnline.setMethod(Payments.METHOD_ONLINE);
        pendingOnline.setPaymentType(Payments.TYPE_CHARGE);
        pendingOnline.setStatus(Payments.STATUS_PENDING);

        AtomicReference<String> capturedStatus = new AtomicReference<>();
        PaymentDAO dao = (PaymentDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PaymentDAO.class},
                (p, m, a) -> switch (m.getName()) {
                    case "findByIdForCustomer" -> pendingOnline;
                    case "setStatus" -> { capturedStatus.set((String) a[1]); yield null; }
                    default -> null;
                });
        PayOSGateway gateway = (PayOSGateway) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PayOSGateway.class},
                (p, m, a) -> { throw new IOException("PayOS down"); });

        PaymentService service = new PaymentService(dao, gateway);
        assertThrows(IOException.class, () -> service.createPayOSCheckoutUrl(1, 77, "r", "c"));
        assertEquals(Payments.STATUS_FAILED, capturedStatus.get());
    }

    @Test
    void confirmOnlinePaymentRejectsWhenPayOSNotYetPaid() {
        Payments pendingOnline = new Payments();
        pendingOnline.setPaymentId(77);
        pendingOnline.setMethod(Payments.METHOD_ONLINE);
        pendingOnline.setPaymentType(Payments.TYPE_CHARGE);
        pendingOnline.setStatus(Payments.STATUS_PENDING);

        AtomicBoolean setStatusCalled = new AtomicBoolean(false);
        PaymentDAO dao = (PaymentDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PaymentDAO.class},
                (p, m, a) -> switch (m.getName()) {
                    case "findByIdForCustomer" -> pendingOnline;
                    case "setStatus" -> { setStatusCalled.set(true); yield null; }
                    default -> null;
                });
        PayOSGateway gateway = (PayOSGateway) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PayOSGateway.class},
                (p, m, a) -> "PROCESSING");

        PaymentService service = new PaymentService(dao, gateway);
        assertThrows(IllegalArgumentException.class, () -> service.confirmOnlinePayment(1, 77));
        assertFalse(setStatusCalled.get());
    }

    @Test
    void confirmOnlinePaymentClosesPendingChargeWhenPayOSExpiredOrCancelled() {
        Payments pendingOnline = new Payments();
        pendingOnline.setPaymentId(77);
        pendingOnline.setMethod(Payments.METHOD_ONLINE);
        pendingOnline.setPaymentType(Payments.TYPE_CHARGE);
        pendingOnline.setStatus(Payments.STATUS_PENDING);

        AtomicReference<String> capturedStatus = new AtomicReference<>();
        PaymentDAO dao = (PaymentDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PaymentDAO.class},
                (p, m, a) -> switch (m.getName()) {
                    case "findByIdForCustomer" -> pendingOnline;
                    case "setStatus" -> { capturedStatus.set((String) a[1]); yield null; }
                    default -> null;
                });

        PayOSGateway expiredGateway = (PayOSGateway) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PayOSGateway.class},
                (p, m, a) -> "EXPIRED");
        PaymentService expiredService = new PaymentService(dao, expiredGateway);
        IllegalArgumentException ex = assertThrows(IllegalArgumentException.class,
                () -> expiredService.confirmOnlinePayment(1, 77));
        assertTrue(ex.getMessage().contains("hết hạn"));
        assertEquals(Payments.STATUS_FAILED, capturedStatus.get());

        pendingOnline.setStatus(Payments.STATUS_PENDING);
        capturedStatus.set(null);
        PayOSGateway cancelledGateway = (PayOSGateway) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PayOSGateway.class},
                (p, m, a) -> "CANCELLED");
        PaymentService cancelledService = new PaymentService(dao, cancelledGateway);
        assertThrows(IllegalArgumentException.class, () -> cancelledService.confirmOnlinePayment(1, 77));
        assertEquals(Payments.STATUS_FAILED, capturedStatus.get());
    }

    @Test
    void confirmOnlinePaymentOnAlreadyPaidPaymentNeverCallsPayOSAgain() {
        Payments alreadyPaid = new Payments();
        alreadyPaid.setPaymentId(77);
        alreadyPaid.setMethod(Payments.METHOD_ONLINE);
        alreadyPaid.setPaymentType(Payments.TYPE_CHARGE);
        alreadyPaid.setStatus(Payments.STATUS_PAID);

        AtomicBoolean gatewayCalled = new AtomicBoolean(false);
        PaymentDAO dao = (PaymentDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PaymentDAO.class},
                (p, m, a) -> "findByIdForCustomer".equals(m.getName()) ? alreadyPaid : null);
        PayOSGateway gateway = (PayOSGateway) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PayOSGateway.class},
                (p, m, a) -> { gatewayCalled.set(true); return "PAID"; });

        PaymentService service = new PaymentService(dao, gateway);
        assertThrows(IllegalArgumentException.class, () -> service.confirmOnlinePayment(1, 77));
        assertFalse(gatewayCalled.get());
    }

    @Test
    void pollOnlinePaymentStatusHandlesPendingPaidAndExpired() throws Exception {
        Payments pending = new Payments();
        pending.setPaymentId(77);
        pending.setAppointmentId(10);
        pending.setAmount(new BigDecimal("150000"));
        pending.setMethod(Payments.METHOD_ONLINE);
        pending.setPaymentType(Payments.TYPE_CHARGE);
        pending.setStatus(Payments.STATUS_PENDING);

        AtomicReference<String> capturedStatus = new AtomicReference<>();
        PaymentDAO dao = (PaymentDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PaymentDAO.class},
                (p, m, a) -> switch (m.getName()) {
                    case "findByIdForCustomer" -> pending;
                    case "setStatus" -> { capturedStatus.set((String) a[1]); yield null; }
                    default -> null;
                });

        AtomicReference<String> mockPayosStatus = new AtomicReference<>("PENDING");
        PayOSGateway gateway = (PayOSGateway) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PayOSGateway.class},
                (p, m, a) -> "getPaymentStatus".equals(m.getName()) ? mockPayosStatus.get() : null);

        PaymentService service = new PaymentService(dao, gateway);

        PaymentService.OnlineStatusCheck checkPending = service.pollOnlinePaymentStatus(1, 77);
        assertEquals("PENDING", checkPending.status());
        assertNull(capturedStatus.get());

        mockPayosStatus.set("EXPIRED");
        PaymentService.OnlineStatusCheck checkExpired = service.pollOnlinePaymentStatus(1, 77);
        assertEquals("EXPIRED", checkExpired.status());
        assertEquals(Payments.STATUS_FAILED, capturedStatus.get());

        pending.setStatus(Payments.STATUS_PENDING);
        capturedStatus.set(null);
        mockPayosStatus.set("PAID");
        PaymentService.OnlineStatusCheck checkPaid = service.pollOnlinePaymentStatus(1, 77);
        assertEquals("PAID", checkPaid.status());
        assertEquals(Payments.STATUS_PAID, capturedStatus.get());
    }

    @Test
    void cancelPendingPaymentCallsPayOSCancelForOnlineCharge() throws Exception {
        Payments pendingOnline = new Payments();
        pendingOnline.setPaymentId(77);
        pendingOnline.setAppointmentId(10);
        pendingOnline.setMethod(Payments.METHOD_ONLINE);
        pendingOnline.setPaymentType(Payments.TYPE_CHARGE);
        pendingOnline.setStatus(Payments.STATUS_PENDING);

        AtomicReference<String> capturedDaoStatus = new AtomicReference<>();
        AtomicReference<Long> capturedCancelOrderCode = new AtomicReference<>();
        PaymentDAO dao = (PaymentDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PaymentDAO.class},
                (p, m, a) -> switch (m.getName()) {
                    case "findByIdForCustomer" -> pendingOnline;
                    case "setStatus" -> { capturedDaoStatus.set((String) a[1]); yield null; }
                    default -> null;
                });
        PayOSGateway gateway = (PayOSGateway) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PayOSGateway.class},
                (p, m, a) -> {
                    if ("cancel".equals(m.getName())) {
                        capturedCancelOrderCode.set((Long) a[0]);
                    }
                    return null;
                });

        PaymentService service = new PaymentService(dao, gateway);
        Payments cancelled = service.cancelPendingPayment(1, 77);

        assertEquals(Payments.STATUS_FAILED, cancelled.getStatus());
        assertEquals(Payments.STATUS_FAILED, capturedDaoStatus.get());
        assertEquals(77L, capturedCancelOrderCode.get());
    }

    @Test
    void cancelPendingPaymentSkipsPayOSCancelForCashCharge() throws Exception {
        Payments pendingCash = new Payments();
        pendingCash.setPaymentId(91);
        pendingCash.setAppointmentId(12);
        pendingCash.setMethod(Payments.METHOD_CASH);
        pendingCash.setPaymentType(Payments.TYPE_CHARGE);
        pendingCash.setStatus(Payments.STATUS_PENDING);

        AtomicBoolean cancelCalled = new AtomicBoolean(false);
        PaymentDAO dao = (PaymentDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PaymentDAO.class},
                (p, m, a) -> switch (m.getName()) {
                    case "findByIdForCustomer" -> pendingCash;
                    case "setStatus" -> null;
                    default -> null;
                });
        PayOSGateway gateway = (PayOSGateway) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PayOSGateway.class},
                (p, m, a) -> { if ("cancel".equals(m.getName())) cancelCalled.set(true); return null; });

        PaymentService service = new PaymentService(dao, gateway);
        service.cancelPendingPayment(1, 91);

        assertFalse(cancelCalled.get());
    }

    @Test
    void cancelPendingPaymentStillSucceedsWhenPayOSCancelThrows() throws Exception {
        Payments pendingOnline = new Payments();
        pendingOnline.setPaymentId(77);
        pendingOnline.setAppointmentId(10);
        pendingOnline.setMethod(Payments.METHOD_ONLINE);
        pendingOnline.setPaymentType(Payments.TYPE_CHARGE);
        pendingOnline.setStatus(Payments.STATUS_PENDING);

        PaymentDAO dao = (PaymentDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PaymentDAO.class},
                (p, m, a) -> switch (m.getName()) {
                    case "findByIdForCustomer" -> pendingOnline;
                    case "setStatus" -> null;
                    default -> null;
                });
        PayOSGateway gateway = (PayOSGateway) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PayOSGateway.class},
                (p, m, a) -> { throw new RuntimeException("PayOS unreachable"); });

        PaymentService service = new PaymentService(dao, gateway);
        Payments cancelled = service.cancelPendingPayment(1, 77);

        assertEquals(Payments.STATUS_FAILED, cancelled.getStatus());
    }

    @Test
    void confirmOnlineRejectsRefundAndForwardsExpectedAmountToGateway() throws Exception {
        Payments refund = new Payments();
        refund.setPaymentId(95);
        refund.setMethod(Payments.METHOD_ONLINE);
        refund.setPaymentType(Payments.TYPE_REFUND);
        refund.setStatus(Payments.STATUS_PENDING);
        refund.setAmount(new BigDecimal("100000"));

        Payments charge = new Payments();
        charge.setPaymentId(96);
        charge.setMethod(Payments.METHOD_ONLINE);
        charge.setPaymentType(Payments.TYPE_CHARGE);
        charge.setStatus(Payments.STATUS_PENDING);
        charge.setAmount(new BigDecimal("250000"));

        PaymentDAO dao = (PaymentDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PaymentDAO.class},
                (p, m, a) -> switch (m.getName()) {
                    case "findByIdForCustomer" -> ((int) a[0] == 95) ? refund : charge;
                    case "setStatus" -> null;
                    default -> null;
                });
        AtomicReference<BigDecimal> forwardedAmount = new AtomicReference<>();
        PayOSGateway gateway = (PayOSGateway) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PayOSGateway.class},
                (p, m, a) -> {
                    if ("getPaymentStatus".equals(m.getName())) {
                        forwardedAmount.set((BigDecimal) a[1]);
                        return "PAID";
                    }
                    return null;
                });

        PaymentService service = new PaymentService(dao, gateway);
        assertThrows(IllegalArgumentException.class, () -> service.confirmOnlinePayment(1, 95));
        Payments confirmed = service.confirmOnlinePayment(1, 96);
        assertEquals(Payments.STATUS_PAID, confirmed.getStatus());
        assertEquals(new BigDecimal("250000"), forwardedAmount.get());
    }
}
