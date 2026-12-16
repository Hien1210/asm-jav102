package com.petcare.controllers;

import com.petcare.utils.PublicIds;

import com.petcare.services.*;
import com.petcare.utils.QrCodeUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.math.BigDecimal;
import java.sql.SQLException;
import java.util.UUID;

@WebServlet("/staff/qr-tai-quay")
public class CounterQrServlet extends HttpServlet {
    private final PaymentService payments = new PaymentService();
    private final WalkInBookingService bookings = new WalkInBookingService();

    static final class Checkout {
        final int customer, appointment;
        UUID key = UUID.randomUUID();
        int payment;
        PayOSGateway.PaymentLinkResult link;

        Checkout(int customer, int appointment) {
            this.customer = customer;
            this.appointment = appointment;
        }

        synchronized String status(PaymentService service) throws IOException, SQLException {
            if (payment == 0) return "NEW";
            return service.pollOnlinePaymentStatus(customer, payment).status();
        }

        synchronized String prepare(PaymentService service, WalkInBookingService bookings,
                                    String url, boolean retry) throws IOException, SQLException {
            if (payment != 0) {
                String state = status(service);
                if ("PAID".equals(state)) return state;
                if ("PENDING".equals(state)) return link == null ? "CHECK" : state;
                if (!retry) return "CLOSED";
                key = UUID.randomUUID();
                payment = 0;
                link = null;
            }
            BigDecimal amount = bookings.findRemaining(customer, appointment);
            payment = service.initiatePayment(customer, appointment, amount, "ONLINE", key);
            link = service.createPayOSCheckout(customer, payment, url, url);
            return "PENDING";
        }
    }

    static String open(HttpServletRequest req, int customer, int appointment) {
        String token = UUID.randomUUID().toString();
        req.getSession().setAttribute("counterQr." + token, new Checkout(customer, appointment));
        return req.getContextPath() + "/staff/qr-tai-quay?id=" + token;
    }

    private Checkout lookup(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        resp.setHeader("Cache-Control", "no-store");
        Object value = req.getSession(false).getAttribute("counterQr." + req.getParameter("id"));
        if (value instanceof Checkout checkout) return checkout;
        resp.sendError(404, "Phiên thanh toán không còn hiệu lực.");
        return null;
    }

    @Override protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws IOException, ServletException {
        Checkout checkout = lookup(req, resp);
        if (checkout == null) return;
        req.setAttribute("appointmentId", checkout.appointment);
        req.getRequestDispatcher("/WEB-INF/views/staff/counterQr.jsp").forward(req, resp);
    }

    @Override protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        Checkout checkout = lookup(req, resp);
        if (checkout == null) return;
        resp.setContentType("text/plain;charset=UTF-8");
        String action = req.getParameter("action");
        try {
            if ("poll".equals(action)) {
                resp.getWriter().print(checkout.status(payments));
                return;
            }
            if (!"start".equals(action) && !"retry".equals(action)) {
                resp.sendError(400);
                return;
            }
            String callback = req.getRequestURL() + "?id=" + req.getParameter("id");
            synchronized (checkout) {
                String state = checkout.prepare(payments, bookings, callback, "retry".equals(action));
                if ("PENDING".equals(state)) {
                    var link = checkout.link;
                    String image = QrCodeUtil.toPngDataUri(link.qrCode(), 320);
                    if (image.isEmpty()) throw new IOException("Missing QR");
                    resp.setHeader("X-Amount", Long.toString(link.amount()));
                    resp.setHeader("X-Expires", Long.toString(link.expiredAt()));
                    resp.setHeader("X-Payment", PublicIds.code("payment",checkout.payment));
                    resp.getWriter().print(image);
                } else {
                    resp.getWriter().print(state);
                }
            }
        } catch (SQLException | IOException | IllegalArgumentException e) {
            log("Counter QR appointment " + checkout.appointment, e);
            if (!resp.isCommitted()) resp.setStatus(503);
        }
    }
}
