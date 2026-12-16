package com.petcare.services;

import com.petcare.daos.NotificationDAO;
import com.petcare.models.NotificationPrefs;
import com.petcare.models.Notifications;
import org.junit.jupiter.api.Test;

import java.sql.SQLException;
import java.util.Collections;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

class NotificationServiceTest {

    private static class FakeNotificationDAO implements NotificationDAO {
        int lastReadId;
        boolean lastReadFlag;
        int markAllUserId;
        int lastPinId;
        int lastDismissId;
        int clearReadUserId;
        NotificationPrefs storedPrefs = new NotificationPrefs(5, true, true, true, true, false);
        int createCalls = 0;

        @Override
        public List<Notifications> findByUser(int userId, String typeFilter) {
            return Collections.emptyList();
        }

        @Override
        public int create(int userId, Integer appointmentId, String type, String channel, String content, String status) {
            createCalls++;
            return 1;
        }

        @Override
        public void setReadState(int notificationId, int userId, boolean read) {
            this.lastReadId = notificationId;
            this.lastReadFlag = read;
        }

        @Override
        public void markAllRead(int userId) {
            this.markAllUserId = userId;
        }

        @Override
        public void togglePin(int notificationId, int userId) {
            this.lastPinId = notificationId;
        }

        @Override
        public void dismiss(int notificationId, int userId) {
            this.lastDismissId = notificationId;
        }

        @Override
        public void clearRead(int userId) {
            this.clearReadUserId = userId;
        }

        @Override
        public NotificationPrefs getPreferences(int userId) {
            return storedPrefs;
        }

        @Override
        public void savePreferences(int userId, NotificationPrefs prefs) {
            this.storedPrefs = prefs;
        }
    }

    @Test
    void delegatesInboxActionsAndRejectsInvalidIds() throws Exception {
        FakeNotificationDAO dao = new FakeNotificationDAO();
        NotificationService service = new NotificationService(dao);

        assertThrows(IllegalArgumentException.class, () -> service.setReadState(5, 0, true));
        assertThrows(IllegalArgumentException.class, () -> service.togglePin(5, -1));
        assertThrows(IllegalArgumentException.class, () -> service.dismiss(5, 0));
        assertThrows(IllegalArgumentException.class, () -> service.savePreferences(5, null));

        service.setReadState(5, 11, true);
        assertEquals(11, dao.lastReadId);
        assertTrue(dao.lastReadFlag);

        service.markAllRead(5);
        assertEquals(5, dao.markAllUserId);

        service.togglePin(5, 12);
        assertEquals(12, dao.lastPinId);

        service.dismiss(5, 13);
        assertEquals(13, dao.lastDismissId);

        service.clearRead(5);
        assertEquals(5, dao.clearReadUserId);
    }

    @Test
    void respectsPreferencesWhenPersistingNotifications() throws SQLException {
        FakeNotificationDAO dao = new FakeNotificationDAO();
        NotificationService service = new NotificationService(dao);

        NotificationPrefs mutedPayment = new NotificationPrefs(5, true, true, false, true, false);
        service.savePreferences(5, mutedPayment);

        service.notifyCustomer(5, 99, Notifications.TYPE_OTHER, "payment_paid", "T", "Paid");
        assertEquals(0, dao.createCalls);

        service.notifyCustomer(5, 99, Notifications.TYPE_CONFIRMATION, "booking_success", "T", "Booked");
        assertEquals(1, dao.createCalls);
    }
}
