package com.petcare.services;

import com.petcare.daos.NotificationDAO;
import com.petcare.daos.NotificationDAOImpl;
import com.petcare.models.NotificationPrefs;
import com.petcare.models.Notifications;
import com.petcare.websocket.NotificationEndpoint;

import java.sql.SQLException;
import java.util.List;

public class NotificationService {

    private final NotificationDAO notificationDAO;

    public NotificationService() {
        this(new NotificationDAOImpl());
    }

    public NotificationService(NotificationDAO notificationDAO) {
        this.notificationDAO = notificationDAO;
    }

    public List<Notifications> listUserNotifications(int userId, String typeFilter) throws SQLException {
        return notificationDAO.findByUser(userId, typeFilter);
    }

    public void setReadState(int userId, int notificationId, boolean read) throws SQLException {
        if (notificationId <= 0) {
            throw new IllegalArgumentException("Mã thông báo không hợp lệ.");
        }
        try {
            notificationDAO.setReadState(notificationId, userId, read);
        } catch (SQLException e) {
            if (e.getErrorCode() == 51070) {
                throw new IllegalArgumentException("Thông báo không tồn tại hoặc không thuộc tài khoản của bạn.");
            }
            throw e;
        }
    }

    public void markAllRead(int userId) throws SQLException {
        notificationDAO.markAllRead(userId);
    }

    public void togglePin(int userId, int notificationId) throws SQLException {
        if (notificationId <= 0) {
            throw new IllegalArgumentException("Mã thông báo không hợp lệ.");
        }
        try {
            notificationDAO.togglePin(notificationId, userId);
        } catch (SQLException e) {
            if (e.getErrorCode() == 51070) {
                throw new IllegalArgumentException("Thông báo không tồn tại hoặc không thuộc tài khoản của bạn.");
            }
            throw e;
        }
    }

    public void dismiss(int userId, int notificationId) throws SQLException {
        if (notificationId <= 0) {
            throw new IllegalArgumentException("Mã thông báo không hợp lệ.");
        }
        try {
            notificationDAO.dismiss(notificationId, userId);
        } catch (SQLException e) {
            if (e.getErrorCode() == 51070) {
                throw new IllegalArgumentException("Thông báo không tồn tại hoặc không thuộc tài khoản của bạn.");
            }
            throw e;
        }
    }

    public void clearRead(int userId) throws SQLException {
        notificationDAO.clearRead(userId);
    }

    public NotificationPrefs getPreferences(int userId) throws SQLException {
        return notificationDAO.getPreferences(userId);
    }

    public void savePreferences(int userId, NotificationPrefs prefs) throws SQLException {
        if (prefs == null) {
            throw new IllegalArgumentException("Tùy chọn thông báo không hợp lệ.");
        }
        prefs.setUserId(userId);
        notificationDAO.savePreferences(userId, prefs);
    }

    /**
     * Persists a PUSH notification into dbo.Notifications (best-effort so DB permission gaps
     * never block the primary booking/payment/cancel action) and sends a realtime WebSocket toast.
     */
    public void notifyCustomer(int userId, Integer appointmentId, String dbType,
                               String wsType, String title, String content) {
        try {
            NotificationPrefs prefs = notificationDAO.getPreferences(userId);
            if (shouldPersistForPrefs(prefs, dbType, wsType)) {
                notificationDAO.create(userId, appointmentId, dbType,
                        Notifications.CHANNEL_PUSH, content, Notifications.STATUS_SENT);
            }
        } catch (SQLException ignored) {
            // Do not fail the customer action if dbo.Notifications write is unavailable.
        }
        NotificationEndpoint.notifyUser(userId, wsType, title, content);
    }

    private static boolean shouldPersistForPrefs(NotificationPrefs prefs, String dbType, String wsType) {
        if (prefs == null) {
            return true;
        }
        if (wsType != null && wsType.contains("payment")) {
            return prefs.isNotifyPayment();
        }
        if (wsType != null && wsType.contains("review")) {
            return prefs.isNotifyReview();
        }
        if (Notifications.TYPE_REMINDER.equalsIgnoreCase(dbType)) {
            return prefs.isNotifyReminder();
        }
        if (Notifications.TYPE_CONFIRMATION.equalsIgnoreCase(dbType)
                || Notifications.TYPE_CANCELLATION.equalsIgnoreCase(dbType)) {
            return prefs.isNotifyBooking();
        }
        return true;
    }
}
