package com.petcare.models;

import java.time.LocalDateTime;

public class NotificationPrefs {
    private int userId;
    private boolean notifyBooking = true;
    private boolean notifyReminder = true;
    private boolean notifyPayment = true;
    private boolean notifyReview = true;
    private boolean emailAlerts = false;
    private LocalDateTime updatedAt;

    public NotificationPrefs() {
    }

    public NotificationPrefs(int userId, boolean notifyBooking, boolean notifyReminder,
                             boolean notifyPayment, boolean notifyReview, boolean emailAlerts) {
        this.userId = userId;
        this.notifyBooking = notifyBooking;
        this.notifyReminder = notifyReminder;
        this.notifyPayment = notifyPayment;
        this.notifyReview = notifyReview;
        this.emailAlerts = emailAlerts;
    }

    public int getUserId() {
        return userId;
    }

    public void setUserId(int userId) {
        this.userId = userId;
    }

    public boolean isNotifyBooking() {
        return notifyBooking;
    }

    public void setNotifyBooking(boolean notifyBooking) {
        this.notifyBooking = notifyBooking;
    }

    public boolean isNotifyReminder() {
        return notifyReminder;
    }

    public void setNotifyReminder(boolean notifyReminder) {
        this.notifyReminder = notifyReminder;
    }

    public boolean isNotifyPayment() {
        return notifyPayment;
    }

    public void setNotifyPayment(boolean notifyPayment) {
        this.notifyPayment = notifyPayment;
    }

    public boolean isNotifyReview() {
        return notifyReview;
    }

    public void setNotifyReview(boolean notifyReview) {
        this.notifyReview = notifyReview;
    }

    public boolean isEmailAlerts() {
        return emailAlerts;
    }

    public void setEmailAlerts(boolean emailAlerts) {
        this.emailAlerts = emailAlerts;
    }

    public LocalDateTime getUpdatedAt() {
        return updatedAt;
    }

    public void setUpdatedAt(LocalDateTime updatedAt) {
        this.updatedAt = updatedAt;
    }
}
