package com.petcare.controllers;

import com.petcare.utils.PublicIds;

import com.petcare.daos.AppointmentDAOImpl;
import com.petcare.daos.PaymentDAOImpl;
import com.petcare.models.Appointments;
import com.petcare.utils.DateUtil;
import com.petcare.models.Notifications;
import com.petcare.models.Users;
import com.petcare.services.AppointmentSearch;
import com.petcare.services.BookingService;
import com.petcare.services.InvoicePdf;
import com.petcare.services.NotificationService;
import com.petcare.utils.DateUtil;
import com.petcare.utils.SessionUtil;
import com.petcare.websocket.NotificationEndpoint;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import java.io.IOException;
import java.sql.SQLException;
import java.util.List;

@WebServlet(name = "LichHenKhachHangServlet", urlPatterns = {"/customer/lich-hen"})
public class LichHenKhachHangServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    private final BookingService bookingService = new BookingService();
    private final NotificationService notificationService = new NotificationService();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        response.setCharacterEncoding("UTF-8");

        if (!requireCustomer(request, response)) {
            return;
        }
        if (request.getParameter("invoiceId") != null) {
            showInvoice(request, response);
            return;
        }
        popFlash(request);

        int customerId = SessionUtil.getCurrentUser(request).getUserId();
        String statusFilter = trimOrDefault(request.getParameter("status"), "ALL");
        String typeFilter = trimOrDefault(request.getParameter("type"), "ALL");

        request.setAttribute("activeCustomerNav", "appointments");
        request.setAttribute("statusFilter", statusFilter);
        request.setAttribute("typeFilter", typeFilter);
        request.setAttribute("highlightId", trimOrDefault(request.getParameter("highlight"), ""));

        try {
            List<Appointments> allAppointments = bookingService.listCustomerAppointments(customerId, "ALL", "ALL");
            int totalCount = allAppointments.size();
            int activeCount = 0;
            int completedCount = 0;
            int cancelledCount = 0;
            int unpaidCount = 0;
            int reviewableCount = 0;
            java.math.BigDecimal totalUnpaid = java.math.BigDecimal.ZERO;
            for (Appointments appt : allAppointments) {
                String st = appt.getStatus();
                if (Appointments.STATUS_PENDING.equals(st) || Appointments.STATUS_CONFIRMED.equals(st)
                        || Appointments.STATUS_CHECKED_IN.equals(st) || Appointments.STATUS_IN_PROGRESS.equals(st)) {
                    activeCount++;
                } else if (Appointments.STATUS_COMPLETED.equals(st)) {
                    completedCount++;
                } else if (Appointments.STATUS_CANCELLED.equals(st) || Appointments.STATUS_NO_SHOW.equals(st)) {
                    cancelledCount++;
                }
                if (appt.isPayable()) {
                    unpaidCount++;
                    totalUnpaid = totalUnpaid.add(appt.getRemainingAmount());
                }
                if (appt.isReviewable()) {
                    reviewableCount++;
                }
            }
            request.setAttribute("totalCount", totalCount);
            request.setAttribute("activeCount", activeCount);
            request.setAttribute("completedCount", completedCount);
            request.setAttribute("cancelledCount", cancelledCount);
            request.setAttribute("unpaidCount", unpaidCount);
            request.setAttribute("formattedTotalUnpaid", com.petcare.utils.DateUtil.formatVnd(totalUnpaid));
            request.setAttribute("reviewableCount", reviewableCount);

            AppointmentSearch search = AppointmentSearch.parse(statusFilter, typeFilter,
                    trimOrDefault(request.getParameter("q"), ""),
                    trimOrDefault(request.getParameter("payment"), "ALL"),
                    trimOrDefault(request.getParameter("from"), ""),
                    trimOrDefault(request.getParameter("to"), ""),
                    trimOrDefault(request.getParameter("min"), ""),
                    trimOrDefault(request.getParameter("max"), ""));
            request.setAttribute("appointments", allAppointments.stream().filter(search::matches).toList());
        } catch (IllegalArgumentException e) {
            request.setAttribute("errorMessage", e.getMessage());
        } catch (SQLException e) {
            request.setAttribute("errorMessage", "Không tải được danh sách lịch hẹn: " + e.getMessage());
        }

        request.getRequestDispatcher("/customer/lichHenDanhSach.jsp").forward(request, response);
    }

    private void showInvoice(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        response.setHeader("Cache-Control", "private, no-store");
        Users customer = SessionUtil.getCurrentUser(request);
        int id;
        try {
            id = Integer.parseInt(request.getParameter("invoiceId"));
        } catch (NumberFormatException e) {
            response.sendError(HttpServletResponse.SC_BAD_REQUEST);
            return;
        }
        try {
            Appointments appt = new AppointmentDAOImpl().findDetailByIdForCustomer(id, customer.getUserId());
            if (appt == null || Appointments.STATUS_DRAFT.equals(appt.getStatus())) {
                response.sendError(HttpServletResponse.SC_NOT_FOUND);
                return;
            }
            var payments = new PaymentDAOImpl().findByAppointment(id);
            if ("pdf".equals(request.getParameter("format"))) {
                byte[] pdf = InvoicePdf.create(appt, customer.getFullName(), payments,
                        getServletContext().getResource("/assets/images/logo.png"));
                response.setContentType("application/pdf");
                response.setHeader("Content-Disposition", "attachment; filename=petcare-hoa-don-" + PublicIds.code("appointment",id) + ".pdf");
                response.setContentLength(pdf.length);
                response.getOutputStream().write(pdf);
                return;
            }
            request.setAttribute("payments", payments);
            request.setAttribute("appt", appt);
            request.setAttribute("customerName", customer.getFullName());
            request.setAttribute("refunded", DateUtil.formatVnd(appt.getRefundedAmount()));
            request.setAttribute("activeCustomerNav", "appointments");
        } catch (SQLException e) {
            log("Không tải được hóa đơn #" + id, e);
            response.sendError(HttpServletResponse.SC_INTERNAL_SERVER_ERROR, "Không tải được hóa đơn.");
            return;
        }
        request.getRequestDispatcher("/WEB-INF/views/customer/hoaDon.jsp").forward(request, response);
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
        String action = request.getParameter("action");
        HttpSession session = request.getSession(true);

        try {
            if ("cancel".equals(action)) {
                int appointmentId;
                try {
                    appointmentId = Integer.parseInt(trimOrDefault(request.getParameter("appointmentId"), ""));
                } catch (NumberFormatException e) {
                    throw new IllegalArgumentException("Mã lịch hẹn không hợp lệ.");
                }
                String reason = request.getParameter("cancelReason");
                bookingService.cancelByCustomer(customerId, appointmentId, reason);

                session.setAttribute("apptSuccess", "Đã hủy lịch hẹn #" + PublicIds.code("appointment", appointmentId) + " thành công.");
                notificationService.notifyCustomer(
                        customerId,
                        appointmentId,
                        Notifications.TYPE_CANCELLATION,
                        "booking_cancelled",
                        "Đã hủy lịch hẹn",
                        "Lịch hẹn #" + PublicIds.code("appointment", appointmentId) + " của bạn đã được hủy. Lý do: " + reason.trim());
                NotificationEndpoint.notifyRoles(
                        new String[]{Users.ROLE_ADMIN, Users.ROLE_STAFF},
                        "booking_cancelled",
                        "Khách hàng hủy lịch",
                        customerName + " vừa hủy lịch hẹn #" + PublicIds.code("appointment", appointmentId) + ".");
            } else {
                throw new IllegalArgumentException("Hành động không hợp lệ.");
            }
        } catch (IllegalArgumentException | SQLException e) {
            session.setAttribute("apptError", e.getMessage());
        }

        response.sendRedirect(request.getContextPath() + "/customer/lich-hen");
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
        Object success = session.getAttribute("apptSuccess");
        if (success != null) {
            request.setAttribute("successMessage", success);
            session.removeAttribute("apptSuccess");
        }
        Object error = session.getAttribute("apptError");
        if (error != null) {
            request.setAttribute("errorMessage", error);
            session.removeAttribute("apptError");
        }
    }

    private String trimOrDefault(String value, String fallback) {
        return (value == null || value.isBlank()) ? fallback : value.trim();
    }
}
