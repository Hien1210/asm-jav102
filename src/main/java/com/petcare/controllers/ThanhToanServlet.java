package com.petcare.controllers;

import com.petcare.utils.PublicIds;

import com.petcare.models.AppointmentBalance;
import com.petcare.models.Notifications;
import com.petcare.models.Payments;
import com.petcare.models.Users;
import com.petcare.services.NotificationService;
import com.petcare.services.PayOSGateway;
import com.petcare.services.PaymentService;
import com.petcare.utils.DateUtil;
import com.petcare.utils.PayOSClient;
import com.petcare.utils.QrCodeUtil;
import com.petcare.utils.SessionUtil;
import com.petcare.utils.ValidationUtil;
import com.petcare.websocket.NotificationEndpoint;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import java.io.IOException;
import java.io.Serializable;
import java.math.BigDecimal;
import java.sql.SQLException;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

@WebServlet(name = "ThanhToanServlet", urlPatterns = {"/customer/thanh-toan"})
public class ThanhToanServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    private static final String SESSION_PAYMENT_KEY = "customerPaymentIdempotencyKey";
    private static final String SESSION_ACTIVE_PAYOS_QR = "customerActivePayOSQr";

    private final PaymentService paymentService = new PaymentService();
    private final NotificationService notificationService = new NotificationService();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        response.setCharacterEncoding("UTF-8");

        if (!requireCustomer(request, response)) {
            return;
        }

        int customerId = SessionUtil.getCurrentUser(request).getUserId();

        if ("pollStatus".equals(trim(request.getParameter("action")))) {
            handlePollStatus(request, response, customerId);
            return;
        }

        String orderCodeParam = trim(request.getParameter("orderCode"));
        String cancelParam = trim(request.getParameter("cancel"));
        if (!orderCodeParam.isEmpty() && !cancelParam.isEmpty()) {
            HttpSession returnSession = request.getSession(true);
            try {
                int paymentId = Integer.parseInt(PublicIds.resolve("payos",orderCodeParam));
                clearActiveQrIfMatches(returnSession, paymentId);
                if ("true".equalsIgnoreCase(cancelParam)) {
                    paymentService.cancelPendingPayment(customerId, paymentId);
                    String statusParam = trim(request.getParameter("status"));
                    if ("EXPIRED".equalsIgnoreCase(statusParam)) {
                        returnSession.setAttribute("payError",
                                "Mã QR thanh toán PayOS đã hết hạn. Vui lòng tạo giao dịch mới để thanh toán.");
                    } else {
                        returnSession.setAttribute("paySuccess", "Bạn đã hủy thanh toán online.");
                    }
                } else {
                    Payments settled = paymentService.confirmOnlinePayment(customerId, paymentId);
                    returnSession.setAttribute("paySuccess", "Thanh toán trực tuyến thành công! Giao dịch #"
                            + PublicIds.code("payment", paymentId) + " (" + settled.getFormattedAmount() + ") đã hoàn tất.");
                    notifyPaid(customerId, SessionUtil.getCurrentUser(request).getFullName(),
                            settled.getAppointmentId(), paymentId, settled.getFormattedAmount());
                }
            } catch (IllegalArgumentException | SQLException | IOException e) {
                returnSession.setAttribute("payError", e.getMessage());
            }
            response.sendRedirect(request.getContextPath() + "/customer/thanh-toan");
            return;
        }

        popFlash(request);

        HttpSession session = request.getSession(true);
        UUID freshKey = UUID.randomUUID();
        session.setAttribute(SESSION_PAYMENT_KEY, freshKey.toString());

        request.setAttribute("activeCustomerNav", "payments");
        request.setAttribute("paymentKey", freshKey.toString());
        request.setAttribute("selectedAppointmentId", trim(request.getParameter("appointmentId")));
        request.setAttribute("payosTimeoutSeconds", PayOSClient.resolveLinkTimeoutSeconds());

        loadPaymentData(request, customerId);
        attachActivePayOSQr(request, session);
        request.getRequestDispatcher("/customer/thanhToan.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        response.setCharacterEncoding("UTF-8");

        if (!requireCustomer(request, response)) {
            return;
        }

        int customerId = SessionUtil.getCurrentUser(request).getUserId();
        String customerName = SessionUtil.getCurrentUser(request).getFullName();
        String action = trim(request.getParameter("action"));
        HttpSession session = request.getSession(true);

        try {
            if (action.isEmpty() || "pay".equals(action)) {
                String checkoutUrl = handleInitiatePayment(request, session, customerId, customerName);
                if (checkoutUrl != null) {
                    response.sendRedirect(checkoutUrl);
                    return;
                }
            } else if ("confirmOnline".equals(action)) {
                int paymentId = parseIntRequired(request.getParameter("paymentId"), "Mã giao dịch không hợp lệ.");
                try {
                    Payments settled = paymentService.confirmOnlinePayment(customerId, paymentId);
                    clearActiveQrIfMatches(session, paymentId);
                    session.setAttribute("paySuccess",
                            "Xác nhận thanh toán trực tuyến #" + PublicIds.code("payment", paymentId) + " (" + settled.getFormattedAmount()
                                    + ") cho lịch hẹn #" + PublicIds.code("appointment", settled.getAppointmentId()) + " thành công!");
                    notifyPaid(customerId, customerName, settled.getAppointmentId(), paymentId, settled.getFormattedAmount());
                } catch (IllegalArgumentException ex) {
                    if (ex.getMessage() != null && (ex.getMessage().contains("hết hạn") || ex.getMessage().contains("đã bị hủy"))) {
                        clearActiveQrIfMatches(session, paymentId);
                    }
                    throw ex;
                }
            } else if ("cancelPending".equals(action)) {
                int paymentId = parseIntRequired(request.getParameter("paymentId"), "Mã giao dịch không hợp lệ.");
                Payments cancelled = paymentService.cancelPendingPayment(customerId, paymentId);
                clearActiveQrIfMatches(session, paymentId);
                session.setAttribute("paySuccess",
                        "Đã hủy yêu cầu thanh toán đang chờ #" + PublicIds.code("payment", paymentId) + " (lịch hẹn #"
                                + PublicIds.code("appointment", cancelled.getAppointmentId()) + "). Số dư thanh toán đã được hoàn lại hạn mức.");
            } else {
                throw new IllegalArgumentException("Hành động thanh toán không hợp lệ.");
            }
        } catch (IllegalArgumentException | SQLException | IOException e) {
            session.setAttribute("payError", e.getMessage());
        }

        String redirect = request.getContextPath() + "/customer/thanh-toan";
        String apptParam = trim(request.getParameter("appointmentId"));
        if (!apptParam.isEmpty() && session.getAttribute("payError") != null) {
            redirect += "?appointmentId=" + PublicIds.code("appointment",apptParam);
        }
        response.sendRedirect(redirect);
    }

    /**
     * Initiates a payment. For CASH, registers the pending counter payment and returns null (the
     * caller redirects locally). For ONLINE, returns the PayOS checkoutUrl to redirect the
     * customer's browser to; returns null if PayOS could not be reached (payError already set).
     */
    private String handleInitiatePayment(HttpServletRequest request, HttpSession session,
                                          int customerId, String customerName) throws SQLException {
        int appointmentId = parseIntRequired(request.getParameter("appointmentId"),
                "Vui lòng chọn lịch hẹn cần thanh toán.");
        BigDecimal amount = parseDecimalRequired(request.getParameter("amount"));
        String method = trim(request.getParameter("method")).toUpperCase();
        if (Payments.METHOD_ONLINE.equals(method) && !PayOSClient.isConfigured()) {
            throw new IllegalArgumentException("PayOS chưa được cấu hình. Chưa tạo giao dịch mới. "
                    + "Bạn có thể chọn tiền mặt tại quầy hoặc liên hệ nhân viên.");
        }
        UUID paymentKey = resolvePaymentKey(request, session);

        int paymentId = paymentService.initiatePayment(customerId, appointmentId, amount, method, paymentKey);
        session.removeAttribute(SESSION_PAYMENT_KEY);

        if (Payments.METHOD_ONLINE.equals(method)) {
            String baseUrl = request.getScheme() + "://" + request.getServerName()
                    + (("http".equals(request.getScheme()) && request.getServerPort() == 80)
                       || ("https".equals(request.getScheme()) && request.getServerPort() == 443)
                       ? "" : ":" + request.getServerPort())
                    + request.getContextPath() + "/customer/thanh-toan";
            try {
                PayOSGateway.PaymentLinkResult link = paymentService.createPayOSCheckout(
                        customerId, paymentId, baseUrl, baseUrl);
                String qrDataUri = QrCodeUtil.toPngDataUri(link.qrCode(), 240);
                if (!qrDataUri.isEmpty()) {
                    long timeoutSec = PayOSClient.resolveLinkTimeoutSeconds();
                    long expiredAt = link.expiredAt() > 0
                            ? link.expiredAt()
                            : (Instant.now().getEpochSecond() + timeoutSec);
                    PayOSQrView qrView = new PayOSQrView(
                            paymentId,
                            appointmentId,
                            qrDataUri,
                            link.checkoutUrl(),
                            link.bin(),
                            link.accountNumber(),
                            link.accountName(),
                            DateUtil.formatVnd(amount),
                            link.description(),
                            expiredAt,
                            timeoutSec
                    );
                    session.setAttribute(SESSION_ACTIVE_PAYOS_QR, qrView);
                    return request.getContextPath() + "/customer/thanh-toan#payosQrCard";
                }
                return link.checkoutUrl();
            } catch (IOException e) {
                session.setAttribute("payError", "Không thể kết nối tới PayOS. Vui lòng thử lại sau.");
                return null;
            }
        } else {
            session.setAttribute("paySuccess",
                    "Đã đăng ký thanh toán tiền mặt tại quầy (#" + PublicIds.code("payment", paymentId) + " — " + DateUtil.formatVnd(amount)
                            + ") cho lịch hẹn #" + PublicIds.code("appointment", appointmentId) + ". Nhân viên sẽ xác nhận khi bạn thanh toán trực tiếp.");
            notificationService.notifyCustomer(
                    customerId,
                    appointmentId,
                    Notifications.TYPE_OTHER,
                    "payment_pending",
                    "Đăng ký thanh toán tại quầy",
                    "Yêu cầu thanh toán tiền mặt #" + PublicIds.code("payment", paymentId) + " (" + DateUtil.formatVnd(amount)
                            + ") cho lịch hẹn #" + PublicIds.code("appointment", appointmentId) + " đang chờ nhân viên xác nhận tại quầy.");
            NotificationEndpoint.notifyRoles(new String[]{Users.ROLE_ADMIN, Users.ROLE_STAFF}, "new_payment",
                    "Khách đăng ký trả tiền mặt tại quầy",
                    customerName + " vừa đăng ký trả tiền mặt #" + PublicIds.code("payment", paymentId) + " cho lịch hẹn #" + PublicIds.code("appointment", appointmentId) + ".");
            return null;
        }
    }

    private void notifyPaid(int customerId, String customerName, Integer appointmentId, int paymentId, String formattedAmt) {
        notificationService.notifyCustomer(
                customerId,
                appointmentId,
                Notifications.TYPE_OTHER,
                "payment_paid",
                "Thanh toán thành công",
                "Giao dịch #" + PublicIds.code("payment", paymentId) + " (" + formattedAmt + ") cho lịch hẹn #"
                        + PublicIds.code("appointment", appointmentId) + " đã được xác nhận thành công.");
        NotificationEndpoint.notifyRoles(
                new String[]{Users.ROLE_ADMIN, Users.ROLE_STAFF},
                "payment_paid",
                "Khách hàng đã thanh toán Online",
                customerName + " vừa hoàn tất thanh toán " + formattedAmt + " cho lịch hẹn #" + PublicIds.code("appointment", appointmentId) + ".");
    }

    private void loadPaymentData(HttpServletRequest request, int customerId) {
        try {
            List<AppointmentBalance> allBalances = paymentService.getAllAppointmentBalances(customerId);
            List<AppointmentBalance> payable = new ArrayList<>();
            BigDecimal totalRemaining = BigDecimal.ZERO;
            for (AppointmentBalance b : allBalances) {
                if (b.getRemainingAmount().signum() > 0) {
                    payable.add(b);
                    totalRemaining = totalRemaining.add(b.getRemainingAmount());
                }
            }

            List<Payments> history = paymentService.getPaymentHistory(customerId);
            List<Payments> pendingPayments = new ArrayList<>();
            BigDecimal totalPaid = BigDecimal.ZERO;
            for (Payments p : history) {
                if (Payments.TYPE_CHARGE.equals(p.getPaymentType()) && Payments.STATUS_PAID.equals(p.getStatus())) {
                    totalPaid = totalPaid.add(p.getAmount());
                } else if (Payments.TYPE_REFUND.equals(p.getPaymentType()) && Payments.STATUS_PAID.equals(p.getStatus())) {
                    totalPaid = totalPaid.subtract(p.getAmount());
                }
                if (Payments.TYPE_CHARGE.equals(p.getPaymentType()) && Payments.STATUS_PENDING.equals(p.getStatus())) {
                    pendingPayments.add(p);
                }
            }

            request.setAttribute("appointments", payable);
            request.setAttribute("payableAppointments", payable);
            request.setAttribute("allBalances", allBalances);
            request.setAttribute("paymentHistory", history);
            request.setAttribute("pendingPayments", pendingPayments);
            request.setAttribute("payableCount", payable.size());
            request.setAttribute("pendingCount", pendingPayments.size());
            request.setAttribute("totalRemainingRaw", totalRemaining);
            request.setAttribute("formattedTotalRemaining", DateUtil.formatVnd(totalRemaining));
            request.setAttribute("formattedTotalPaid", DateUtil.formatVnd(totalPaid.max(BigDecimal.ZERO)));
        } catch (SQLException e) {
            request.setAttribute("errorMessage",
                    "Không tải được dữ liệu thanh toán: " + e.getMessage());
        }
    }

    private UUID resolvePaymentKey(HttpServletRequest request, HttpSession session) {
        String submitted = request.getParameter("paymentKey");
        if (!ValidationUtil.isBlank(submitted)) {
            try {
                return UUID.fromString(submitted.trim());
            } catch (IllegalArgumentException ignored) {
                throw new IllegalArgumentException("Mã chống trùng giao dịch không hợp lệ. Vui lòng tải lại trang.");
            }
        }
        Object sessionKey = session.getAttribute(SESSION_PAYMENT_KEY);
        if (sessionKey instanceof String s && !s.isBlank()) {
            return UUID.fromString(s);
        }
        return UUID.randomUUID();
    }

    private int parseIntRequired(String raw, String message) {
        try {
            return Integer.parseInt(raw == null ? "" : raw.trim());
        } catch (NumberFormatException e) {
            throw new IllegalArgumentException(message);
        }
    }

    private BigDecimal parseDecimalRequired(String raw) {
        if (ValidationUtil.isBlank(raw)) {
            throw new IllegalArgumentException("Vui lòng nhập số tiền thanh toán.");
        }
        try {
            return new BigDecimal(raw.trim().replace(",", "").replace(" ", ""));
        } catch (NumberFormatException e) {
            throw new IllegalArgumentException("Số tiền thanh toán không hợp lệ.");
        }
    }

    private boolean requireCustomer(HttpServletRequest request, HttpServletResponse response) throws IOException {
        if (!SessionUtil.isLoggedIn(request)) {
            response.sendRedirect(request.getContextPath() + "/login");
            return false;
        }
        if (!SessionUtil.hasRole(request, Users.ROLE_CUSTOMER)) {
            response.sendRedirect(request.getContextPath() + "/home");
            return false;
        }
        return true;
    }

    private void popFlash(HttpServletRequest request) {
        HttpSession session = request.getSession(false);
        if (session == null) {
            return;
        }
        Object success = session.getAttribute("paySuccess");
        if (success != null) {
            request.setAttribute("successMessage", success);
            session.removeAttribute("paySuccess");
        }
        Object error = session.getAttribute("payError");
        if (error != null) {
            request.setAttribute("errorMessage", error);
            session.removeAttribute("payError");
        }
    }

    private void handlePollStatus(HttpServletRequest request, HttpServletResponse response, int customerId)
            throws IOException {
        response.setContentType("application/json; charset=UTF-8");
        response.setHeader("Cache-Control", "no-store");
        try {
            int paymentId = parseIntRequired(request.getParameter("paymentId"), "Mã giao dịch không hợp lệ.");
            PaymentService.OnlineStatusCheck check = paymentService.pollOnlinePaymentStatus(customerId, paymentId);
            HttpSession session = request.getSession(false);
            if (Payments.STATUS_PAID.equals(check.status())) {
                clearActiveQrIfMatches(session, paymentId);
                if (session != null) {
                    session.setAttribute("paySuccess", check.message());
                }
                if (check.payment() != null) {
                    notifyPaid(customerId, SessionUtil.getCurrentUser(request).getFullName(),
                            check.payment().getAppointmentId(), paymentId, check.payment().getFormattedAmount());
                }
            } else if ("EXPIRED".equals(check.status()) || "CANCELLED".equals(check.status())
                    || Payments.STATUS_FAILED.equals(check.status())) {
                clearActiveQrIfMatches(session, paymentId);
            }
            writeJson(response, HttpServletResponse.SC_OK, check.status(), check.message());
        } catch (IllegalArgumentException | SQLException | IOException e) {
            writeJson(response, HttpServletResponse.SC_OK, "ERROR", e.getMessage());
        }
    }

    private void attachActivePayOSQr(HttpServletRequest request, HttpSession session) {
        if (session == null) {
            return;
        }
        Object raw = session.getAttribute(SESSION_ACTIVE_PAYOS_QR);
        if (!(raw instanceof PayOSQrView qrView)) {
            return;
        }
        Object pendingObj = request.getAttribute("pendingPayments");
        boolean stillPending = false;
        if (pendingObj instanceof List<?> list) {
            for (Object item : list) {
                if (item instanceof Payments p && p.getPaymentId() == qrView.getPaymentId()
                        && Payments.STATUS_PENDING.equals(p.getStatus())) {
                    stillPending = true;
                    break;
                }
            }
        }
        if (!stillPending) {
            session.removeAttribute(SESSION_ACTIVE_PAYOS_QR);
            return;
        }
        request.setAttribute("activePayOSQr", qrView);
        request.setAttribute("serverNowEpochSeconds", Instant.now().getEpochSecond());
    }

    private void clearActiveQrIfMatches(HttpSession session, int paymentId) {
        if (session == null) {
            return;
        }
        Object raw = session.getAttribute(SESSION_ACTIVE_PAYOS_QR);
        if (raw instanceof PayOSQrView qrView && qrView.getPaymentId() == paymentId) {
            session.removeAttribute(SESSION_ACTIVE_PAYOS_QR);
        }
    }

    private void writeJson(HttpServletResponse response, int statusCode, String status, String message)
            throws IOException {
        response.setStatus(statusCode);
        String json = "{\"status\":\"" + escapeJson(status) + "\",\"message\":\"" + escapeJson(message) + "\"}";
        response.getWriter().write(json);
    }

    private String escapeJson(String value) {
        if (value == null) {
            return "";
        }
        StringBuilder sb = new StringBuilder(value.length());
        for (int i = 0; i < value.length(); i++) {
            char ch = value.charAt(i);
            switch (ch) {
                case '"' -> sb.append("\\\"");
                case '\\' -> sb.append("\\\\");
                case '\n' -> sb.append("\\n");
                case '\r' -> sb.append("\\r");
                case '\t' -> sb.append("\\t");
                default -> {
                    if (ch < 0x20) {
                        sb.append(String.format("\\u%04x", (int) ch));
                    } else {
                        sb.append(ch);
                    }
                }
            }
        }
        return sb.toString();
    }

    public static final class PayOSQrView implements Serializable {
        private static final long serialVersionUID = 1L;
        private final int paymentId;
        private final int appointmentId;
        private final String qrImageDataUri;
        private final String checkoutUrl;
        private final String bin;
        private final String accountNumber;
        private final String accountName;
        private final String formattedAmount;
        private final String description;
        private final long expiredAt;
        private final long timeoutSeconds;

        public PayOSQrView(int paymentId, int appointmentId, String qrImageDataUri, String checkoutUrl,
                           String bin, String accountNumber, String accountName, String formattedAmount,
                           String description, long expiredAt, long timeoutSeconds) {
            this.paymentId = paymentId;
            this.appointmentId = appointmentId;
            this.qrImageDataUri = qrImageDataUri;
            this.checkoutUrl = checkoutUrl;
            this.bin = bin;
            this.accountNumber = accountNumber;
            this.accountName = accountName;
            this.formattedAmount = formattedAmount;
            this.description = description;
            this.expiredAt = expiredAt;
            this.timeoutSeconds = timeoutSeconds;
        }

        public int getPaymentId() { return paymentId; }
        public int getAppointmentId() { return appointmentId; }
        public String getQrImageDataUri() { return qrImageDataUri; }
        public String getCheckoutUrl() { return checkoutUrl; }
        public String getBin() { return bin; }
        public String getAccountNumber() { return accountNumber; }
        public String getAccountName() { return accountName; }
        public String getFormattedAmount() { return formattedAmount; }
        public String getDescription() { return description; }
        public long getExpiredAt() { return expiredAt; }
        public long getTimeoutSeconds() { return timeoutSeconds; }
    }

    private String trim(String value) {
        return value == null ? "" : value.trim();
    }
}
