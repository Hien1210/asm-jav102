package com.petcare.daos;

import com.petcare.models.NotificationPrefs;
import com.petcare.models.Notifications;

import java.sql.SQLException;
import java.util.List;

public interface NotificationDAO {

    List<Notifications> findByUser(int userId, String typeFilter) throws SQLException;

    int create(int userId, Integer appointmentId, String type, String channel, String content, String status)
            throws SQLException;

    default void setReadState(int notificationId, int userId, boolean read) throws SQLException {
        throw new UnsupportedOperationException("setReadState not implemented");
    }

    default void markAllRead(int userId) throws SQLException {
        throw new UnsupportedOperationException("markAllRead not implemented");
    }

    default void togglePin(int notificationId, int userId) throws SQLException {
        throw new UnsupportedOperationException("togglePin not implemented");
    }

    default void dismiss(int notificationId, int userId) throws SQLException {
        throw new UnsupportedOperationException("dismiss not implemented");
    }

    default void clearRead(int userId) throws SQLException {
        throw new UnsupportedOperationException("clearRead not implemented");
    }

    default NotificationPrefs getPreferences(int userId) throws SQLException {
        return new NotificationPrefs(userId, true, true, true, true, false);
    }

    default void savePreferences(int userId, NotificationPrefs prefs) throws SQLException {
        throw new UnsupportedOperationException("savePreferences not implemented");
    }
}
