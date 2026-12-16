package com.petcare.controllers;

import com.petcare.models.NotificationPrefs;
import com.petcare.models.Notifications;
import com.petcare.models.Users;
import com.petcare.services.NotificationService;
import com.petcare.utils.SessionUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

@WebServlet(name = "ThongBaoServlet", urlPatterns = {"/customer/thong-bao"})
public class ThongBaoServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    private final NotificationService notificationService = new NotificationService();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        response.setCharacterEncoding("UTF-8");

        if (!requireCustomer(request, response)) {
            return;
        }
        popFlash(request);

        int customerId = SessionUtil.getCurrentUser(request).getUserId();
        String typeFilter = normalizeTypeFilter(request.getParameter("type"));
        String stateFilter = normalizeStateFilter(request.getParameter("state"));

        request.setAttribute("activeCustomerNav", "notifications");
        request.setAttribute("typeFilter", typeFilter);
        request.setAttribute("stateFilter", stateFilter);

        try {
            List<Notifications> all = notificationService.listUserNotifications(customerId, "ALL");
            int confirmCount = 0;
            int reminderCount = 0;
            int cancelCount = 0;
            int otherCount = 0;
            int unreadCount = 0;
            int pinnedCount = 0;
            List<Notifications> filtered = new ArrayList<>();

            for (Notifications n : all) {
                String t = n.getType() == null ? "" : n.getType().trim().toUpperCase();
                switch (t) {
                    case Notifications.TYPE_CONFIRMATION -> confirmCount++;
                    case Notifications.TYPE_REMINDER -> reminderCount++;
                    case Notifications.TYPE_CANCELLATION -> cancelCount++;
                    default -> otherCount++;
                }
                if (!n.isRead()) {
                    unreadCount++;
                }
                if (n.isPinned()) {
                    pinnedCount++;
                }
                boolean matchType = "ALL".equals(typeFilter) || typeFilter.equals(t);
                boolean matchState = switch (stateFilter) {
                    case "UNREAD" -> !n.isRead();
                    case "PINNED" -> n.isPinned();
                    default -> true;
                };
                if (matchType && matchState) {
                    filtered.add(n);
                }
            }

            request.setAttribute("totalCount", all.size());
            request.setAttribute("unreadCount", unreadCount);
            request.setAttribute("pinnedCount", pinnedCount);
            request.setAttribute("confirmCount", confirmCount);
            request.setAttribute("reminderCount", reminderCount);
            request.setAttribute("cancelCount", cancelCount);
            request.setAttribute("otherCount", otherCount);
            request.setAttribute("notifications", filtered);
            request.setAttribute("notificationPrefs", notificationService.getPreferences(customerId));
        } catch (SQLException e) {
            request.setAttribute("errorMessage", "Không tải được danh sách thông báo: " + e.getMessage());
        }

        request.getRequestDispatcher("/customer/thongBao.jsp").forward(request, response);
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
        String action = trim(request.getParameter("action"));
        String typeFilter = normalizeTypeFilter(request.getParameter("type"));
        String stateFilter = normalizeStateFilter(request.getParameter("state"));
        HttpSession session = request.getSession(true);

        try {
            switch (action) {
                case "markRead" -> {
                    int id = parseId(request.getParameter("notificationId"));
                    notificationService.setReadState(customerId, id, true);
                    session.setAttribute("notifSuccess", "Đã đánh dấu thông báo #" + id + " là đã đọc.");
                }
                case "markUnread" -> {
                    int id = parseId(request.getParameter("notificationId"));
                    notificationService.setReadState(customerId, id, false);
                    session.setAttribute("notifSuccess", "Đã chuyển thông báo #" + id + " về chưa đọc.");
                }
                case "markAllRead" -> {
                    notificationService.markAllRead(customerId);
                    session.setAttribute("notifSuccess", "Đã đánh dấu toàn bộ thông báo là đã đọc.");
                }
                case "togglePin" -> {
                    int id = parseId(request.getParameter("notificationId"));
                    notificationService.togglePin(customerId, id);
                    session.setAttribute("notifSuccess", "Đã cập nhật trạng thái ghim cho thông báo #" + id + ".");
                }
                case "dismiss" -> {
                    int id = parseId(request.getParameter("notificationId"));
                    notificationService.dismiss(customerId, id);
                    session.setAttribute("notifSuccess", "Đã xóa thông báo #" + id + " khỏi hộp thư.");
                }
                case "clearRead" -> {
                    notificationService.clearRead(customerId);
                    session.setAttribute("notifSuccess", "Đã dọn sạch các thông báo đã đọc (giữ lại thông báo đang ghim).");
                }
                case "savePrefs" -> {
                    NotificationPrefs prefs = new NotificationPrefs(
                            customerId,
                            request.getParameter("notifyBooking") != null,
                            request.getParameter("notifyReminder") != null,
                            request.getParameter("notifyPayment") != null,
                            request.getParameter("notifyReview") != null,
                            request.getParameter("emailAlerts") != null
                    );
                    notificationService.savePreferences(customerId, prefs);
                    session.setAttribute("notifSuccess", "Đã lưu cài đặt nhận thông báo.");
                }
                default -> throw new IllegalArgumentException("Hành động thông báo không hợp lệ.");
            }
        } catch (IllegalArgumentException | SQLException e) {
            session.setAttribute("notifError", e.getMessage());
        }

        String redirect = request.getContextPath() + "/customer/thong-bao?type="
                + URLEncoder.encode(typeFilter, StandardCharsets.UTF_8)
                + "&state=" + URLEncoder.encode(stateFilter, StandardCharsets.UTF_8);
        response.sendRedirect(redirect);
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
        Object success = session.getAttribute("notifSuccess");
        if (success != null) {
            request.setAttribute("successMessage", success);
            session.removeAttribute("notifSuccess");
        }
        Object error = session.getAttribute("notifError");
        if (error != null) {
            request.setAttribute("errorMessage", error);
            session.removeAttribute("notifError");
        }
    }

    private static int parseId(String raw) {
        try {
            int val = Integer.parseInt(trim(raw));
            if (val <= 0) {
                throw new IllegalArgumentException("Mã thông báo không hợp lệ.");
            }
            return val;
        } catch (NumberFormatException e) {
            throw new IllegalArgumentException("Mã thông báo không hợp lệ.");
        }
    }

    private static String normalizeTypeFilter(String raw) {
        String clean = trim(raw).toUpperCase();
        return clean.isEmpty() ? "ALL" : clean;
    }

    private static String normalizeStateFilter(String raw) {
        String clean = trim(raw).toUpperCase();
        if ("UNREAD".equals(clean) || "PINNED".equals(clean)) {
            return clean;
        }
        return "ALL";
    }

    private static String trim(String value) {
        return value == null ? "" : value.trim();
    }
}
