package com.petcare.daos;

import com.petcare.models.NotificationPrefs;
import com.petcare.models.Notifications;
import com.petcare.utils.DBUtil;
import com.petcare.utils.DateUtil;

import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.sql.Timestamp;
import java.sql.Types;
import java.util.ArrayList;
import java.util.List;

public class NotificationDAOImpl implements NotificationDAO {

    private Notifications mapRow(ResultSet rs, boolean withState) throws SQLException {
        Notifications n = new Notifications();
        n.setNotificationId(rs.getInt("notification_id"));
        n.setUserId(rs.getInt("user_id"));
        int apptId = rs.getInt("appointment_id");
        n.setAppointmentId(rs.wasNull() ? null : apptId);
        n.setType(rs.getString("type"));
        n.setChannel(rs.getString("channel"));
        n.setContent(rs.getString("content"));
        n.setStatus(rs.getString("status"));
        Timestamp ts = rs.getTimestamp("created_at");
        n.setCreatedAt(ts != null ? ts.toLocalDateTime() : null);
        if (withState) {
            n.setRead(rs.getBoolean("is_read"));
            n.setPinned(rs.getBoolean("is_pinned"));
            Timestamp readTs = rs.getTimestamp("read_at");
            n.setReadAt(readTs != null ? readTs.toLocalDateTime() : null);
        }
        return n;
    }

    private Notifications mapLocalRow(String[] cols, boolean withState) {
        Notifications n = new Notifications();
        n.setNotificationId(Integer.parseInt(cols[0]));
        n.setUserId(Integer.parseInt(cols[1]));
        n.setAppointmentId(cols[2] != null && !cols[2].isEmpty() ? Integer.parseInt(cols[2]) : null);
        n.setType(cols[3]);
        n.setChannel(cols[4]);
        n.setContent(cols[5]);
        n.setStatus(cols[6]);
        n.setCreatedAt(DateUtil.parseLocalDateTime(cols[7]));
        if (withState && cols.length >= 11) {
            n.setRead("1".equals(cols[8]) || "true".equalsIgnoreCase(cols[8]));
            n.setPinned("1".equals(cols[9]) || "true".equalsIgnoreCase(cols[9]));
            n.setReadAt(DateUtil.parseLocalDateTime(cols[10]));
        }
        return n;
    }

    @Override
    public List<Notifications> findByUser(int userId, String typeFilter) throws SQLException {
        List<Notifications> list = new ArrayList<>();
        boolean filterType = typeFilter != null && !typeFilter.isBlank() && !"ALL".equalsIgnoreCase(typeFilter);
        String stateSql = "SELECT n.notification_id, n.user_id, n.appointment_id, n.type, n.channel, n.content, n.status, n.created_at, "
                + "ISNULL(ns.is_read, 0) AS is_read, ISNULL(ns.is_pinned, 0) AS is_pinned, ns.read_at "
                + "FROM dbo.Notifications n "
                + "LEFT JOIN dbo.NotificationStates ns ON ns.notification_id = n.notification_id AND ns.user_id = n.user_id "
                + "WHERE n.user_id = ? AND ISNULL(ns.is_deleted, 0) = 0"
                + (filterType ? " AND n.type = ?" : "")
                + " ORDER BY ISNULL(ns.is_pinned, 0) DESC, n.created_at DESC, n.notification_id DESC";
        String plainSql = "SELECT notification_id, user_id, appointment_id, type, channel, content, status, created_at "
                + "FROM dbo.Notifications WHERE user_id = ?"
                + (filterType ? " AND type = ?" : "")
                + " ORDER BY created_at DESC, notification_id DESC";

        try (Connection conn = DBUtil.getConnection()) {
            try (PreparedStatement stmt = conn.prepareStatement(stateSql)) {
                stmt.setInt(1, userId);
                if (filterType) {
                    stmt.setString(2, typeFilter.trim().toUpperCase());
                }
                try (ResultSet rs = stmt.executeQuery()) {
                    while (rs.next()) {
                        list.add(mapRow(rs, true));
                    }
                }
                return list;
            } catch (SQLException stateErr) {
                if (stateErr.getErrorCode() != 208 && stateErr.getErrorCode() != 229) {
                    throw stateErr;
                }
                try (PreparedStatement stmt = conn.prepareStatement(plainSql)) {
                    stmt.setInt(1, userId);
                    if (filterType) {
                        stmt.setString(2, typeFilter.trim().toUpperCase());
                    }
                    try (ResultSet rs = stmt.executeQuery()) {
                        while (rs.next()) {
                            list.add(mapRow(rs, false));
                        }
                    }
                }
                return list;
            }
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                String localStateSql = "SELECT n.notification_id, n.user_id, n.appointment_id, n.type, n.channel, n.content, n.status, n.created_at, "
                        + "ISNULL(ns.is_read, 0) AS is_read, ISNULL(ns.is_pinned, 0) AS is_pinned, ns.read_at "
                        + "FROM dbo.Notifications n "
                        + "LEFT JOIN dbo.NotificationStates ns ON ns.notification_id = n.notification_id AND ns.user_id = n.user_id "
                        + "WHERE n.user_id = @p0 AND ISNULL(ns.is_deleted, 0) = 0"
                        + (filterType ? " AND n.type = @p1" : "")
                        + " ORDER BY ISNULL(ns.is_pinned, 0) DESC, n.created_at DESC, n.notification_id DESC";
                try {
                    List<String[]> rows = filterType
                            ? DBUtil.queryLocalSql(localStateSql, DBUtil.localIntParam(userId),
                                    DBUtil.localStringParam(typeFilter.trim().toUpperCase()))
                            : DBUtil.queryLocalSql(localStateSql, DBUtil.localIntParam(userId));
                    for (String[] cols : rows) {
                        list.add(mapLocalRow(cols, true));
                    }
                    return list;
                } catch (SQLException localStateErr) {
                    if (localStateErr.getErrorCode() != 208 && localStateErr.getErrorCode() != 229) {
                        throw localStateErr;
                    }
                    String localPlainSql = "SELECT notification_id, user_id, appointment_id, type, channel, content, status, created_at "
                            + "FROM dbo.Notifications WHERE user_id = @p0"
                            + (filterType ? " AND type = @p1" : "")
                            + " ORDER BY created_at DESC, notification_id DESC";
                    List<String[]> rows = filterType
                            ? DBUtil.queryLocalSql(localPlainSql, DBUtil.localIntParam(userId),
                                    DBUtil.localStringParam(typeFilter.trim().toUpperCase()))
                            : DBUtil.queryLocalSql(localPlainSql, DBUtil.localIntParam(userId));
                    for (String[] cols : rows) {
                        list.add(mapLocalRow(cols, false));
                    }
                    return list;
                }
            }
            throw e;
        }
    }

    @Override
    public int create(int userId, Integer appointmentId, String type, String channel, String content, String status)
            throws SQLException {
        String safeStatus = (status == null || status.isBlank()) ? Notifications.STATUS_SENT : status;
        String safeContent = content != null && content.length() > 500 ? content.substring(0, 500) : content;
        try (Connection conn = DBUtil.getConnection()) {
            try (CallableStatement cs = conn.prepareCall("{call dbo.CreateNotification(?,?,?,?,?,?,?)}")) {
                cs.setInt(1, userId);
                if (appointmentId != null) {
                    cs.setInt(2, appointmentId);
                } else {
                    cs.setNull(2, Types.INTEGER);
                }
                cs.setString(3, type);
                cs.setString(4, channel);
                cs.setString(5, safeContent);
                cs.setString(6, safeStatus);
                cs.registerOutParameter(7, Types.INTEGER);
                cs.execute();
                return cs.getInt(7);
            } catch (SQLException procErr) {
                if (procErr.getErrorCode() == 2812 || procErr.getErrorCode() == 229) {
                    String sql = "INSERT INTO dbo.Notifications(user_id, appointment_id, type, channel, content, status) "
                            + "VALUES (?, ?, ?, ?, ?, ?)";
                    try (PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
                        ps.setInt(1, userId);
                        if (appointmentId != null) {
                            ps.setInt(2, appointmentId);
                        } else {
                            ps.setNull(2, Types.INTEGER);
                        }
                        ps.setString(3, type);
                        ps.setString(4, channel);
                        ps.setString(5, safeContent);
                        ps.setString(6, safeStatus);
                        ps.executeUpdate();
                        try (ResultSet keys = ps.getGeneratedKeys()) {
                            return keys.next() ? keys.getInt(1) : 0;
                        }
                    }
                }
                throw procErr;
            }
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                return DBUtil.executeLocalScalarInt(
                        "DECLARE @nid INT; "
                        + "EXEC dbo.CreateNotification @user_id = @p0, @appointment_id = @p1, @type = @p2, "
                        + "@channel = @p3, @content = @p4, @status = @p5, @notification_id = @nid OUTPUT; "
                        + "SELECT @nid;",
                        DBUtil.localIntParam(userId),
                        DBUtil.localNullableIntParam(appointmentId),
                        DBUtil.localStringParam(type),
                        DBUtil.localStringParam(channel),
                        DBUtil.localStringParam(safeContent),
                        DBUtil.localStringParam(safeStatus));
            }
            throw e;
        }
    }

    @Override
    public void setReadState(int notificationId, int userId, boolean read) throws SQLException {
        try (Connection conn = DBUtil.getConnection();
             CallableStatement cs = conn.prepareCall("{call dbo.SetNotificationReadState(?, ?, ?)}")) {
            cs.setInt(1, notificationId);
            cs.setInt(2, userId);
            cs.setBoolean(3, read);
            cs.execute();
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                DBUtil.executeLocalNonQuery(
                        "EXEC dbo.SetNotificationReadState @notification_id = @p0, @user_id = @p1, @is_read = @p2;",
                        DBUtil.localIntParam(notificationId),
                        DBUtil.localIntParam(userId),
                        DBUtil.localBoolParam(read));
                return;
            }
            throw e;
        }
    }

    @Override
    public void markAllRead(int userId) throws SQLException {
        try (Connection conn = DBUtil.getConnection();
             CallableStatement cs = conn.prepareCall("{call dbo.MarkAllUserNotificationsRead(?)}")) {
            cs.setInt(1, userId);
            cs.execute();
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                DBUtil.executeLocalNonQuery(
                        "EXEC dbo.MarkAllUserNotificationsRead @user_id = @p0;",
                        DBUtil.localIntParam(userId));
                return;
            }
            throw e;
        }
    }

    @Override
    public void togglePin(int notificationId, int userId) throws SQLException {
        try (Connection conn = DBUtil.getConnection();
             CallableStatement cs = conn.prepareCall("{call dbo.ToggleNotificationPin(?, ?)}")) {
            cs.setInt(1, notificationId);
            cs.setInt(2, userId);
            cs.execute();
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                DBUtil.executeLocalNonQuery(
                        "EXEC dbo.ToggleNotificationPin @notification_id = @p0, @user_id = @p1;",
                        DBUtil.localIntParam(notificationId),
                        DBUtil.localIntParam(userId));
                return;
            }
            throw e;
        }
    }

    @Override
    public void dismiss(int notificationId, int userId) throws SQLException {
        try (Connection conn = DBUtil.getConnection();
             CallableStatement cs = conn.prepareCall("{call dbo.DismissUserNotification(?, ?)}")) {
            cs.setInt(1, notificationId);
            cs.setInt(2, userId);
            cs.execute();
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                DBUtil.executeLocalNonQuery(
                        "EXEC dbo.DismissUserNotification @notification_id = @p0, @user_id = @p1;",
                        DBUtil.localIntParam(notificationId),
                        DBUtil.localIntParam(userId));
                return;
            }
            throw e;
        }
    }

    @Override
    public void clearRead(int userId) throws SQLException {
        try (Connection conn = DBUtil.getConnection();
             CallableStatement cs = conn.prepareCall("{call dbo.ClearReadUserNotifications(?)}")) {
            cs.setInt(1, userId);
            cs.execute();
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                DBUtil.executeLocalNonQuery(
                        "EXEC dbo.ClearReadUserNotifications @user_id = @p0;",
                        DBUtil.localIntParam(userId));
                return;
            }
            throw e;
        }
    }

    @Override
    public NotificationPrefs getPreferences(int userId) throws SQLException {
        NotificationPrefs defaults = new NotificationPrefs(userId, true, true, true, true, false);
        try (Connection conn = DBUtil.getConnection()) {
            try (CallableStatement cs = conn.prepareCall("{call dbo.GetUserNotificationPrefs(?)}")) {
                cs.setInt(1, userId);
                try (ResultSet rs = cs.executeQuery()) {
                    if (rs.next()) {
                        NotificationPrefs p = new NotificationPrefs();
                        p.setUserId(rs.getInt("user_id"));
                        p.setNotifyBooking(rs.getBoolean("notify_booking"));
                        p.setNotifyReminder(rs.getBoolean("notify_reminder"));
                        p.setNotifyPayment(rs.getBoolean("notify_payment"));
                        p.setNotifyReview(rs.getBoolean("notify_review"));
                        p.setEmailAlerts(rs.getBoolean("email_alerts"));
                        Timestamp ts = rs.getTimestamp("updated_at");
                        p.setUpdatedAt(ts != null ? ts.toLocalDateTime() : null);
                        return p;
                    }
                    return defaults;
                }
            } catch (SQLException procErr) {
                if (procErr.getErrorCode() == 2812 || procErr.getErrorCode() == 208 || procErr.getErrorCode() == 229) {
                    return defaults;
                }
                throw procErr;
            }
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                try {
                    List<String[]> rows = DBUtil.queryLocalSql(
                            "EXEC dbo.GetUserNotificationPrefs @user_id = @p0;",
                            DBUtil.localIntParam(userId));
                    if (!rows.isEmpty() && rows.get(0).length >= 6) {
                        String[] cols = rows.get(0);
                        NotificationPrefs p = new NotificationPrefs();
                        p.setUserId(Integer.parseInt(cols[0]));
                        p.setNotifyBooking("1".equals(cols[1]) || "true".equalsIgnoreCase(cols[1]));
                        p.setNotifyReminder("1".equals(cols[2]) || "true".equalsIgnoreCase(cols[2]));
                        p.setNotifyPayment("1".equals(cols[3]) || "true".equalsIgnoreCase(cols[3]));
                        p.setNotifyReview("1".equals(cols[4]) || "true".equalsIgnoreCase(cols[4]));
                        p.setEmailAlerts("1".equals(cols[5]) || "true".equalsIgnoreCase(cols[5]));
                        if (cols.length >= 7) {
                            p.setUpdatedAt(DateUtil.parseLocalDateTime(cols[6]));
                        }
                        return p;
                    }
                    return defaults;
                } catch (SQLException localErr) {
                    if (localErr.getErrorCode() == 2812 || localErr.getErrorCode() == 208 || localErr.getErrorCode() == 229) {
                        return defaults;
                    }
                    throw localErr;
                }
            }
            throw e;
        }
    }

    @Override
    public void savePreferences(int userId, NotificationPrefs prefs) throws SQLException {
        try (Connection conn = DBUtil.getConnection();
             CallableStatement cs = conn.prepareCall("{call dbo.UpsertUserNotificationPrefs(?, ?, ?, ?, ?, ?)}")) {
            cs.setInt(1, userId);
            cs.setBoolean(2, prefs.isNotifyBooking());
            cs.setBoolean(3, prefs.isNotifyReminder());
            cs.setBoolean(4, prefs.isNotifyPayment());
            cs.setBoolean(5, prefs.isNotifyReview());
            cs.setBoolean(6, prefs.isEmailAlerts());
            cs.execute();
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                DBUtil.executeLocalNonQuery(
                        "EXEC dbo.UpsertUserNotificationPrefs @user_id = @p0, @notify_booking = @p1, "
                                + "@notify_reminder = @p2, @notify_payment = @p3, @notify_review = @p4, @email_alerts = @p5;",
                        DBUtil.localIntParam(userId),
                        DBUtil.localBoolParam(prefs.isNotifyBooking()),
                        DBUtil.localBoolParam(prefs.isNotifyReminder()),
                        DBUtil.localBoolParam(prefs.isNotifyPayment()),
                        DBUtil.localBoolParam(prefs.isNotifyReview()),
                        DBUtil.localBoolParam(prefs.isEmailAlerts()));
                return;
            }
            throw e;
        }
    }
}
