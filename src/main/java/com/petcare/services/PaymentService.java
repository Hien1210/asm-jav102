package com.petcare.services;

import com.petcare.daos.PaymentDAO;
import com.petcare.daos.PaymentDAOImpl;
import com.petcare.models.AppointmentBalance;
import com.petcare.models.Payments;
import com.petcare.utils.PayOSClient;

import java.io.IOException;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

public class PaymentService {

    private static final Map<Integer, String> FRIENDLY_ERRORS = new HashMap<>();
    static {
        FRIENDLY_ERRORS.put(51001, "Hệ thống đang xử lý thanh toán khác, vui lòng thử lại.");
        FRIENDLY_ERRORS.put(51016, "Lịch hẹn chưa được xác nhận hoặc đang ở trạng thái nháp, không thể thanh toán.");
        FRIENDLY_ERRORS.put(51017, "Yêu cầu hoàn tiền không hợp lệ.");
        FRIENDLY_ERRORS.put(51018, "Số tiền vượt quá số còn phải thanh toán của lịch hẹn.");
        FRIENDLY_ERRORS.put(51019, "Số tiền hoàn vượt quá số tiền đã thanh toán.");
        FRIENDLY_ERRORS.put(51026, "Giao dịch đã hoàn tất hoặc đã hủy nên không thể thay đổi.");
        FRIENDLY_ERRORS.put(51038, "Không tạo được mã thanh toán, vui lòng thử lại.");
        FRIENDLY_ERRORS.put(51039, "Yêu cầu thanh toán bị trùng, vui lòng tải lại trang và thử lại.");
        FRIENDLY_ERRORS.put(51040, "Lịch hẹn không tồn tại hoặc chưa ở trạng thái hợp lệ để thanh toán.");
        FRIENDLY_ERRORS.put(51041, "Thanh toán online cần nhập mã giao dịch.");
        FRIENDLY_ERRORS.put(51042, "Không tìm thấy giao dịch thanh toán.");
        FRIENDLY_ERRORS.put(51043, "Giao dịch này đã chốt trạng thái cuối và không thể cập nhật thêm.");
        FRIENDLY_ERRORS.put(2627, "Mã giao dịch bị trùng lặp, vui lòng thử lại.");
        FRIENDLY_ERRORS.put(2601, "Mã giao dịch bị trùng lặp, vui lòng thử lại.");
    }

    private final PaymentDAO paymentDAO;
    private final PayOSGateway payOSGateway;

    public PaymentService() {
        this(new PaymentDAOImpl(), new PayOSClient());
    }

    public PaymentService(PaymentDAO paymentDAO) {
        this(paymentDAO, new PayOSClient());
    }

    public PaymentService(PaymentDAO paymentDAO, PayOSGateway payOSGateway) {
        this.paymentDAO = paymentDAO;
        this.payOSGateway = payOSGateway;
    }

    /** The customer's own appointments that still have an outstanding balance. */
    public List<AppointmentBalance> getPayableAppointments(int customerId) throws SQLException {
        List<AppointmentBalance> payable = new ArrayList<>();
        List<AppointmentBalance> all = paymentDAO.findPayableAppointments(customerId);
        if (all == null) {
            return payable;
        }
        for (AppointmentBalance balance : all) {
            if (balance.getRemainingAmount().signum() > 0) {
                payable.add(balance);
            }
        }
        return payable;
    }

    /** All active/completed appointments of the customer with full balance breakdown. */
    public List<AppointmentBalance> getAllAppointmentBalances(int customerId) throws SQLException {
        List<AppointmentBalance> all = paymentDAO.findPayableAppointments(customerId);
        return all != null ? all : new ArrayList<>();
    }

    /** Full payment history (CHARGE and REFUND) across all appointments of customerId. */
    public List<Payments> getPaymentHistory(int customerId) throws SQLException {
        List<Payments> history = paymentDAO.findByCustomer(customerId);
        return history != null ? history : new ArrayList<>();
    }

    /**
     * Records a PENDING charge for one of the customer's own appointments (self-service). For
     * ONLINE, a transaction reference is generated automatically (there is no real payment
     * gateway in this project). The charge stays PENDING until it is settled:
     * {@link #confirmOnlinePayment(int, int)} for ONLINE, or staff confirmation at the counter
     * for CASH.
     *
     * @return the new payment_id
     */
    public int initiatePayment(int customerId, int appointmentId, BigDecimal amount, String method, UUID paymentKey)
            throws SQLException {
        validateAmountAndMethod(amount, method);
        AppointmentBalance target = findOwned(customerId, appointmentId);
        if (target == null) {
            throw new IllegalArgumentException("Lịch hẹn không hợp lệ hoặc không thuộc tài khoản của bạn.");
        }
        if (amount.compareTo(target.getRemainingAmount()) > 0) {
            throw new IllegalArgumentException("Số tiền vượt quá số còn phải thanh toán ("
                    + target.getRemainingAmount() + " đ).");
        }

        String ref = Payments.METHOD_ONLINE.equals(method)
                ? "PC-ONL-" + appointmentId + "-" + System.currentTimeMillis()
                : null;
        return recordPaymentFriendly(appointmentId, amount, method, paymentKey, ref);
    }

    public record OnlineStatusCheck(String status, String message, Payments payment) { }

    /**
     * Customer confirms their own ONLINE payment completed. Verifies the real status with PayOS
     * before marking PAID — never trusts the caller. CASH charges must be confirmed by staff at
     * the counter instead — a customer cannot self-confirm that they paid in cash.
     */
    public Payments confirmOnlinePayment(int customerId, int paymentId) throws SQLException, IOException {
        Payments payment = requireOwnedOnlinePayment(customerId, paymentId);
        if (payment.getStatus() != null && !Payments.STATUS_PENDING.equals(payment.getStatus())) {
            throw new IllegalArgumentException("Giao dịch này đã ở trạng thái cuối (" + payment.getStatusLabel() + ").");
        }
        OnlineStatusCheck check = checkAndSyncPayOSStatus(payment);
        if (!Payments.STATUS_PAID.equals(check.status())) {
            throw new IllegalArgumentException(check.message());
        }
        return check.payment();
    }

    /**
     * Non-throwing status check used by AJAX polling on the embedded PayOS QR screen.
     * Returns PAID, EXPIRED, CANCELLED, FAILED, or PENDING alongside a user-friendly message.
     */
    public OnlineStatusCheck pollOnlinePaymentStatus(int customerId, int paymentId) throws SQLException, IOException {
        Payments payment = requireOwnedOnlinePayment(customerId, paymentId);
        String currentStatus = payment.getStatus();
        if (Payments.STATUS_PAID.equals(currentStatus)) {
            return new OnlineStatusCheck(Payments.STATUS_PAID,
                    "Thanh toán trực tuyến thành công! Giao dịch #" + paymentId + " đã hoàn tất.", payment);
        }
        if (Payments.STATUS_FAILED.equals(currentStatus)) {
            return new OnlineStatusCheck(Payments.STATUS_FAILED,
                    "Giao dịch #" + paymentId + " đã được đóng hoặc hết hạn.", payment);
        }
        return checkAndSyncPayOSStatus(payment);
    }

    private Payments requireOwnedOnlinePayment(int customerId, int paymentId) throws SQLException {
        Payments payment = paymentDAO.findByIdForCustomer(paymentId, customerId);
        if (payment == null) {
            throw new IllegalArgumentException("Không tìm thấy thanh toán này.");
        }
        if (!Payments.METHOD_ONLINE.equals(payment.getMethod()) || Payments.TYPE_REFUND.equals(payment.getPaymentType())) {
            throw new IllegalArgumentException("Thanh toán tiền mặt phải được nhân viên xác nhận tại quầy.");
        }
        return payment;
    }

    private OnlineStatusCheck checkAndSyncPayOSStatus(Payments payment) throws SQLException, IOException {
        int paymentId = payment.getPaymentId();
        String payosStatus = payOSGateway.getPaymentStatus(paymentId, payment.getAmount());
        if (Payments.STATUS_PAID.equals(payosStatus)) {
            try {
                paymentDAO.setStatus(paymentId, Payments.STATUS_PAID);
                payment.setStatus(Payments.STATUS_PAID);
                return new OnlineStatusCheck(Payments.STATUS_PAID,
                        "Thanh toán trực tuyến thành công! Giao dịch #" + paymentId
                                + " (" + payment.getFormattedAmount() + ") đã hoàn tất.",
                        payment);
            } catch (SQLException e) {
                throw new SQLException(FRIENDLY_ERRORS.getOrDefault(e.getErrorCode(),
                        "Không thể xác nhận thanh toán trực tuyến. Vui lòng thử lại."), e.getSQLState(), e.getErrorCode(), e);
            }
        }
        if ("EXPIRED".equalsIgnoreCase(payosStatus)
                || "CANCELLED".equalsIgnoreCase(payosStatus)
                || Payments.STATUS_FAILED.equalsIgnoreCase(payosStatus)) {
            try {
                paymentDAO.setStatus(paymentId, Payments.STATUS_FAILED);
                payment.setStatus(Payments.STATUS_FAILED);
            } catch (SQLException e) {
                throw new SQLException(FRIENDLY_ERRORS.getOrDefault(e.getErrorCode(),
                        "Không thể cập nhật trạng thái giao dịch đã hết hạn."), e.getSQLState(), e.getErrorCode(), e);
            }
            if ("EXPIRED".equalsIgnoreCase(payosStatus)) {
                return new OnlineStatusCheck("EXPIRED",
                        "Mã QR thanh toán PayOS đã hết hạn. Yêu cầu cũ đã được đóng để bạn tạo giao dịch mới.",
                        payment);
            }
            return new OnlineStatusCheck("CANCELLED",
                    "Giao dịch trên PayOS đã bị hủy hoặc thất bại (trạng thái: " + payosStatus
                            + "). Yêu cầu cũ đã được đóng để bạn tạo giao dịch mới.",
                    payment);
        }
        return new OnlineStatusCheck("PENDING",
                "PayOS chưa ghi nhận thanh toán này (trạng thái: " + payosStatus
                        + "). Vui lòng hoàn tất thanh toán trên PayOS rồi kiểm tra lại.",
                payment);
    }

    /**
     * Customer cancels their own PENDING payment attempt (-> FAILED) so the remaining balance is
     * released and they can choose another amount or payment method.
     */
    public Payments cancelPendingPayment(int customerId, int paymentId) throws SQLException {
        Payments payment = paymentDAO.findByIdForCustomer(paymentId, customerId);
        if (payment == null) {
            throw new IllegalArgumentException("Không tìm thấy giao dịch thuộc tài khoản của bạn.");
        }
        if (payment.getPaymentType() != null && !Payments.TYPE_CHARGE.equals(payment.getPaymentType())) {
            throw new IllegalArgumentException("Chỉ có thể hủy yêu cầu thanh toán đang chờ xử lý.");
        }
        if (!Payments.STATUS_PENDING.equals(payment.getStatus())) {
            throw new IllegalArgumentException("Chỉ có thể hủy giao dịch đang ở trạng thái Đang chờ.");
        }
        if (Payments.METHOD_ONLINE.equals(payment.getMethod())) {
            try {
                payOSGateway.cancel(paymentId);
            } catch (Exception gatewayFailure) {
                // Best-effort cleanup; the customer's own cancellation must not be blocked by it.
            }
        }
        try {
            paymentDAO.setStatus(paymentId, Payments.STATUS_FAILED);
            payment.setStatus(Payments.STATUS_FAILED);
            return payment;
        } catch (SQLException e) {
            throw new SQLException(FRIENDLY_ERRORS.getOrDefault(e.getErrorCode(),
                    "Không thể hủy yêu cầu thanh toán đang chờ."), e.getSQLState(), e.getErrorCode(), e);
        }
    }

    /**
     * Creates a real PayOS checkout link for a PENDING ONLINE charge the customer just initiated,
     * using the payment_id as PayOS's orderCode (already unique, no DB column needed for it). On
     * any failure to reach PayOS, the orphaned PENDING charge is cancelled (-> FAILED) so the
     * customer is never left with a charge they cannot act on, then the original error is rethrown.
     *
     * @return the PayOS checkoutUrl to redirect the customer's browser to
     */
    public String createPayOSCheckoutUrl(int customerId, int paymentId, String returnUrl, String cancelUrl)
            throws SQLException, IOException {
        return createPayOSCheckout(customerId, paymentId, returnUrl, cancelUrl).checkoutUrl();
    }

    /**
     * Creates a real PayOS payment link and returns full QR/transfer details + checkoutUrl.
     */
    public PayOSGateway.PaymentLinkResult createPayOSCheckout(int customerId, int paymentId,
                                                              String returnUrl, String cancelUrl)
            throws SQLException, IOException {
        Payments payment = paymentDAO.findByIdForCustomer(paymentId, customerId);
        if (payment == null) {
            throw new IllegalArgumentException("Không tìm thấy giao dịch thuộc tài khoản của bạn.");
        }
        if (!Payments.METHOD_ONLINE.equals(payment.getMethod())) {
            throw new IllegalArgumentException("Chỉ áp dụng cho thanh toán Online.");
        }
        if (!Payments.STATUS_PENDING.equals(payment.getStatus())) {
            throw new IllegalArgumentException("Giao dịch này đã ở trạng thái cuối (" + payment.getStatusLabel() + ").");
        }

        BigDecimal roundedAmount = payment.getAmount().setScale(0, RoundingMode.HALF_UP);
        String description = truncate("PetCare LH" + payment.getAppointmentId(), 25);

        try {
            return payOSGateway.createPaymentLink(
                    paymentId, roundedAmount, description, returnUrl, cancelUrl);
        } catch (IOException e) {
            try {
                cancelPendingPayment(customerId, paymentId);
            } catch (Exception cleanupFailure) {
                // The original PayOS failure is what matters to the caller; swallow cleanup errors.
            }
            throw e;
        }
    }

    private static String truncate(String value, int maxLength) {
        return value.length() <= maxLength ? value : value.substring(0, maxLength);
    }

    /**
     * Nhân viên thu tiền và xác nhận thanh toán ngay tại quầy (CASH hoặc ONLINE) cho lịch hẹn của
     * một khách bất kỳ — khác với {@link #confirmOnlinePayment}, đây là nhân viên xác nhận trực
     * tiếp trước mặt khách nên không bị chặn bởi luật "khách không tự xác nhận tiền mặt".
     *
     * @return the new payment_id
     */
    public int settleAtCounter(int customerId, int appointmentId, BigDecimal amount, String method,
                                String transactionRef) throws SQLException {
        validateAmountAndMethod(amount, method);
        AppointmentBalance target = findOwned(customerId, appointmentId);
        if (target == null) {
            throw new IllegalArgumentException("Lịch hẹn không hợp lệ hoặc không thuộc tài khoản của bạn.");
        }
        if (amount.compareTo(target.getRemainingAmount()) > 0) {
            throw new IllegalArgumentException("Số tiền vượt quá số còn phải thanh toán ("
                    + target.getRemainingAmount() + " đ).");
        }

        String ref = transactionRef == null ? null : transactionRef.trim();
        if (ref != null && ref.isEmpty()) {
            ref = null;
        }
        if (Payments.METHOD_ONLINE.equals(method) && ref == null) {
            throw new IllegalArgumentException("Vui lòng nhập mã giao dịch thanh toán online.");
        }
        if (ref != null && ref.length() > 100) {
            throw new IllegalArgumentException("Mã giao dịch quá dài.");
        }

        int paymentId = recordPaymentFriendly(appointmentId, amount, method, UUID.randomUUID(),
                Payments.METHOD_ONLINE.equals(method) ? ref : null);
        try {
            paymentDAO.setStatus(paymentId, Payments.STATUS_PAID);
        } catch (SQLException e) {
            throw new SQLException(FRIENDLY_ERRORS.getOrDefault(e.getErrorCode(),
                    "Không thể xác nhận thanh toán. Vui lòng thử lại."), e.getSQLState(), e);
        }
        return paymentId;
    }

    private void validateAmountAndMethod(BigDecimal amount, String method) {
        if (amount == null || amount.signum() <= 0) {
            throw new IllegalArgumentException("Số tiền thanh toán phải lớn hơn 0.");
        }
        if (!Payments.METHOD_CASH.equals(method) && !Payments.METHOD_ONLINE.equals(method)) {
            throw new IllegalArgumentException("Phương thức thanh toán không hợp lệ.");
        }
    }

    private int recordPaymentFriendly(int appointmentId, BigDecimal amount, String method, UUID paymentKey,
                                       String transactionRef) throws SQLException {
        try {
            return paymentDAO.recordPayment(appointmentId, amount, method, paymentKey, transactionRef);
        } catch (SQLException e) {
            throw new SQLException(FRIENDLY_ERRORS.getOrDefault(e.getErrorCode(),
                    "Không thể ghi nhận thanh toán. Vui lòng kiểm tra lại và thử lại."), e.getSQLState(), e);
        }
    }

    private AppointmentBalance findOwned(int customerId, int appointmentId) throws SQLException {
        for (AppointmentBalance balance : getPayableAppointments(customerId)) {
            if (balance.getAppointmentId() == appointmentId) {
                return balance;
            }
        }
        return null;
    }
}
