package com.petcare.daos;

import com.petcare.models.AppointmentBalance;
import com.petcare.models.Payments;
import com.petcare.utils.DBUtil;
import com.petcare.utils.DateUtil;

import java.math.BigDecimal;
import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.sql.Types;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

public class PaymentDAOImpl implements PaymentDAO {

    public void confirmCounterCash(int paymentId, int actorId, int appointmentId) throws SQLException {
        try (Connection conn = DBUtil.getConnection();
             CallableStatement stmt = conn.prepareCall("{call dbo.ConfirmCounterCash(?,?,?)}")) {
            stmt.setInt(1, paymentId);
            stmt.setInt(2, actorId);
            stmt.setInt(3, appointmentId);
            stmt.execute();
        } catch (SQLException e) {
            if (!DBUtil.isConnectionFailure(e)) {
                throw e;
            }
            DBUtil.executeLocalNonQuery(
                    "EXEC dbo.ConfirmCounterCash @payment_id = @p0, @actor_id = @p1, @appointment_id = @p2;",
                    DBUtil.localIntParam(paymentId),
                    DBUtil.localIntParam(actorId), DBUtil.localIntParam(appointmentId));
        }
    }

    private Payments mapRow(ResultSet rs) throws SQLException {
        Payments payment = new Payments();
        payment.setPaymentId(rs.getInt("ma_thanh_toan"));
        payment.setAppointmentId(rs.getInt("ma_lich_hen"));
        payment.setAmount(rs.getBigDecimal("so_tien"));
        payment.setMethod(rs.getString("phuong_thuc"));
        payment.setStatus(rs.getString("trang_thai"));
        payment.setTransactionRef(rs.getString("ma_tham_chieu_giao_dich"));
        payment.setPaidAt(rs.getTimestamp("thanh_toan_luc"));
        String key = rs.getString("khoa_thanh_toan");
        payment.setPaymentKey(key != null ? UUID.fromString(key) : null);
        payment.setPaymentType(rs.getString("loai_thanh_toan"));
        int originalId = rs.getInt("ma_thanh_toan_goc");
        payment.setOriginalPaymentId(rs.wasNull() ? null : originalId);
        return payment;
    }

    private Payments mapLocalPaymentRow(String[] cols) {
        Payments payment = new Payments();
        payment.setPaymentId(Integer.parseInt(cols[0]));
        payment.setAppointmentId(Integer.parseInt(cols[1]));
        payment.setAmount(new BigDecimal(cols[2]));
        payment.setMethod(cols[3]);
        payment.setStatus(cols[4]);
        payment.setTransactionRef(cols[5]);
        LocalDateTime paidAt = DateUtil.parseLocalDateTime(cols[6]);
        payment.setPaidAt(paidAt != null ? Timestamp.valueOf(paidAt) : null);
        payment.setPaymentKey(cols[7] != null && !cols[7].isEmpty() ? UUID.fromString(cols[7]) : null);
        payment.setPaymentType(cols[8]);
        payment.setOriginalPaymentId(cols[9] != null && !cols[9].isEmpty() ? Integer.parseInt(cols[9]) : null);
        return payment;
    }

    @Override
    public List<AppointmentBalance> findPayableAppointments(int customerId) throws SQLException {
        List<AppointmentBalance> result = new ArrayList<>();
        String sql = "SELECT a.ma_lich_hen, a.loai_lich_hen, a.trang_thai, a.tong_tien, "
                + "ISNULL((SELECT SUM(p.so_tien) FROM dbo.ThanhToan p "
                + "        WHERE p.ma_lich_hen = a.ma_lich_hen AND p.loai_thanh_toan = 'CHARGE' "
                + "        AND p.trang_thai IN ('PENDING','PAID')), 0) AS paid_or_pending, "
                + "a.ngay_tao, pet.ten AS pet_name, c.ten AS combo_name "
                + "FROM dbo.LichHen a "
                + "JOIN dbo.ThuCung pet ON pet.ma_thu_cung = a.ma_thu_cung "
                + "LEFT JOIN dbo.GoiDichVu c ON c.ma_goi_dich_vu = a.ma_goi_dich_vu "
                + "WHERE a.ma_khach_hang = ? AND a.trang_thai NOT IN ('DRAFT', 'CANCELLED', 'NO_SHOW') "
                + "ORDER BY a.ngay_tao DESC, a.ma_lich_hen DESC";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {
            stmt.setInt(1, customerId);
            try (ResultSet rs = stmt.executeQuery()) {
                while (rs.next()) {
                    AppointmentBalance item = new AppointmentBalance(
                            rs.getInt("ma_lich_hen"),
                            rs.getString("loai_lich_hen"),
                            rs.getString("trang_thai"),
                            rs.getBigDecimal("tong_tien"),
                            rs.getBigDecimal("paid_or_pending"),
                            rs.getTimestamp("ngay_tao"));
                    item.setPetName(rs.getString("pet_name"));
                    item.setDescription(rs.getString("combo_name"));
                    result.add(item);
                }
            }
            return result;
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                String localSql = sql.replace("WHERE a.ma_khach_hang = ?", "WHERE a.ma_khach_hang = @p0");
                for (String[] cols : DBUtil.queryLocalSql(localSql, DBUtil.localIntParam(customerId))) {
                    LocalDateTime created = DateUtil.parseLocalDateTime(cols[5]);
                    AppointmentBalance item = new AppointmentBalance(
                            Integer.parseInt(cols[0]),
                            cols[1],
                            cols[2],
                            new BigDecimal(cols[3]),
                            new BigDecimal(cols[4]),
                            created != null ? Timestamp.valueOf(created) : null);
                    item.setPetName(cols[6]);
                    item.setDescription(cols[7]);
                    result.add(item);
                }
                return result;
            }
            throw e;
        }
    }

    @Override
    public List<Payments> findByAppointment(int appointmentId) throws SQLException {
        List<Payments> payments = new ArrayList<>();
        String sql = "SELECT ma_thanh_toan, ma_lich_hen, so_tien, phuong_thuc, trang_thai, ma_tham_chieu_giao_dich, "
                + "thanh_toan_luc, khoa_thanh_toan, loai_thanh_toan, ma_thanh_toan_goc "
                + "FROM dbo.ThanhToan WHERE ma_lich_hen = ? ORDER BY ma_thanh_toan DESC";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {
            stmt.setInt(1, appointmentId);
            try (ResultSet rs = stmt.executeQuery()) {
                while (rs.next()) {
                    payments.add(mapRow(rs));
                }
            }
            return payments;
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                String localSql = sql.replace("WHERE ma_lich_hen = ?", "WHERE ma_lich_hen = @p0");
                for (String[] cols : DBUtil.queryLocalSql(localSql, DBUtil.localIntParam(appointmentId))) {
                    payments.add(mapLocalPaymentRow(cols));
                }
                return payments;
            }
            throw e;
        }
    }

    @Override
    public List<Payments> findByCustomer(int customerId) throws SQLException {
        List<Payments> payments = new ArrayList<>();
        String sql = "SELECT p.ma_thanh_toan, p.ma_lich_hen, p.so_tien, p.phuong_thuc, p.trang_thai, p.ma_tham_chieu_giao_dich, "
                + "p.thanh_toan_luc, p.khoa_thanh_toan, p.loai_thanh_toan, p.ma_thanh_toan_goc "
                + "FROM dbo.ThanhToan p "
                + "JOIN dbo.LichHen a ON a.ma_lich_hen = p.ma_lich_hen "
                + "WHERE a.ma_khach_hang = ? "
                + "ORDER BY p.ma_thanh_toan DESC";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {
            stmt.setInt(1, customerId);
            try (ResultSet rs = stmt.executeQuery()) {
                while (rs.next()) {
                    payments.add(mapRow(rs));
                }
            }
            return payments;
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                String localSql = sql.replace("WHERE a.ma_khach_hang = ?", "WHERE a.ma_khach_hang = @p0");
                for (String[] cols : DBUtil.queryLocalSql(localSql, DBUtil.localIntParam(customerId))) {
                    payments.add(mapLocalPaymentRow(cols));
                }
                return payments;
            }
            throw e;
        }
    }

    @Override
    public Payments findByIdForCustomer(int paymentId, int customerId) throws SQLException {
        String sql = "SELECT p.ma_thanh_toan, p.ma_lich_hen, p.so_tien, p.phuong_thuc, p.trang_thai, p.ma_tham_chieu_giao_dich, "
                + "p.thanh_toan_luc, p.khoa_thanh_toan, p.loai_thanh_toan, p.ma_thanh_toan_goc "
                + "FROM dbo.ThanhToan p "
                + "JOIN dbo.LichHen a ON a.ma_lich_hen = p.ma_lich_hen "
                + "WHERE p.ma_thanh_toan = ? AND a.ma_khach_hang = ?";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {
            stmt.setInt(1, paymentId);
            stmt.setInt(2, customerId);
            try (ResultSet rs = stmt.executeQuery()) {
                return rs.next() ? mapRow(rs) : null;
            }
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                String localSql = sql.replace("WHERE p.ma_thanh_toan = ? AND a.ma_khach_hang = ?",
                        "WHERE p.ma_thanh_toan = @p0 AND a.ma_khach_hang = @p1");
                List<String[]> rows = DBUtil.queryLocalSql(localSql,
                        DBUtil.localIntParam(paymentId), DBUtil.localIntParam(customerId));
                return rows.isEmpty() ? null : mapLocalPaymentRow(rows.get(0));
            }
            throw e;
        }
    }

    @Override
    public int recordPayment(int appointmentId, BigDecimal amount, String method, UUID paymentKey,
                             String transactionRef) throws SQLException {
        try (Connection conn = DBUtil.getConnection();
             CallableStatement stmt = conn.prepareCall("{call dbo.RecordPayment(?,?,?,?,?,?,?,?)}")) {
            stmt.setInt(1, appointmentId);
            stmt.setBigDecimal(2, amount);
            stmt.setString(3, method);
            stmt.setString(4, paymentKey != null ? paymentKey.toString() : null);
            stmt.registerOutParameter(5, Types.INTEGER);
            stmt.setString(6, Payments.TYPE_CHARGE);
            stmt.setNull(7, Types.INTEGER);
            if (transactionRef != null && !transactionRef.isBlank()) {
                stmt.setString(8, transactionRef.trim());
            } else {
                stmt.setNull(8, Types.NVARCHAR);
            }
            stmt.execute();
            return stmt.getInt(5);
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                String cleanRef = (transactionRef != null && !transactionRef.isBlank()) ? transactionRef.trim() : null;
                return DBUtil.executeLocalScalarInt(
                        "DECLARE @pid INT; "
                        + "EXEC dbo.RecordPayment @appointment_id = @p0, @amount = @p1, @method = @p2, "
                        + "@payment_key = @p3, @payment_id = @pid OUTPUT, @payment_type = 'CHARGE', "
                        + "@original_payment_id = NULL, @transaction_ref = @p4; "
                        + "SELECT @pid;",
                        DBUtil.localIntParam(appointmentId),
                        DBUtil.localDecimalParam(amount),
                        DBUtil.localStringParam(method),
                        DBUtil.localGuidParam(paymentKey),
                        DBUtil.localStringParam(cleanRef));
            }
            throw e;
        }
    }

    @Override
    public void setStatus(int paymentId, String status) throws SQLException {
        // The nested procedures share this transaction and PetCare's transaction-scoped lock.
        String sql = """
                SET NOCOUNT ON;
                SET XACT_ABORT ON;
                BEGIN TRY
                    BEGIN TRANSACTION;
                    DECLARE @pid int=?, @outcome varchar(10)=?, @appointment int;
                    EXEC dbo.SetPaymentStatus @payment_id=@pid,@status=@outcome;
                    IF @outcome='PAID'
                    BEGIN
                        SELECT @appointment=a.ma_lich_hen
                        FROM dbo.ThanhToan p JOIN dbo.LichHen a ON a.ma_lich_hen=p.ma_lich_hen
                        WHERE p.ma_thanh_toan=@pid AND p.phuong_thuc='ONLINE' AND p.loai_thanh_toan='CHARGE'
                          AND p.trang_thai='PAID' AND a.trang_thai='PENDING'
                          AND a.tong_tien <= (SELECT SUM(CASE WHEN t.loai_thanh_toan='CHARGE' THEN t.so_tien ELSE -t.so_tien END)
                              FROM dbo.ThanhToan t WHERE t.ma_lich_hen=a.ma_lich_hen AND t.trang_thai='PAID');
                        IF @appointment IS NOT NULL
                            EXEC dbo.SetAppointmentStatus @appointment_id=@appointment,@status='CONFIRMED';
                    END;
                    COMMIT;
                END TRY
                BEGIN CATCH
                    IF XACT_STATE()<>0 ROLLBACK;
                    THROW;
                END CATCH;
                """;
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {
            stmt.setInt(1, paymentId);
            stmt.setString(2, status);
            stmt.execute();
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                DBUtil.executeLocalNonQuery(
                        sql.replace("@pid int=?, @outcome varchar(10)=?", "@pid int=@p0, @outcome varchar(10)=@p1"),
                        DBUtil.localIntParam(paymentId),
                        DBUtil.localStringParam(status));
                return;
            }
            throw e;
        }
    }
}
