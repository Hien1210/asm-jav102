package com.petcare.daos;

import com.petcare.models.Appointments;
import com.petcare.models.Reviews;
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
import java.util.ArrayList;
import java.util.List;

public class ReviewDAOImpl implements ReviewDAO {

    @Override
    public void submitReview(int appointmentId, int customerId, int rating, String comment) throws SQLException {
        String cleanComment = (comment == null || comment.isBlank()) ? null : comment.trim();
        try (Connection conn = DBUtil.getConnection();
             CallableStatement stmt = conn.prepareCall("{call dbo.SubmitReview(?,?,?,?)}")) {
            stmt.setInt(1, appointmentId);
            stmt.setInt(2, customerId);
            stmt.setByte(3, (byte) rating);
            if (cleanComment != null) {
                stmt.setString(4, cleanComment);
            } else {
                stmt.setNull(4, Types.NVARCHAR);
            }
            stmt.execute();
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                DBUtil.executeLocalNonQuery(
                        "EXEC dbo.SubmitReview @appointment_id = @p0, @customer_id = @p1, "
                        + "@rating = @p2, @comment = @p3;",
                        DBUtil.localIntParam(appointmentId),
                        DBUtil.localIntParam(customerId),
                        DBUtil.localIntParam(rating),
                        DBUtil.localStringParam(cleanComment));
                return;
            }
            throw e;
        }
    }

    @Override
    public void updateReview(int reviewId, int customerId, int rating, String comment) throws SQLException {
        String cleanComment = (comment == null || comment.isBlank()) ? null : comment.trim();
        try (Connection conn = DBUtil.getConnection()) {
            try (CallableStatement stmt = conn.prepareCall("{call dbo.UpdateCustomerReview(?,?,?,?)}")) {
                stmt.setInt(1, reviewId);
                stmt.setInt(2, customerId);
                stmt.setByte(3, (byte) rating);
                if (cleanComment != null) {
                    stmt.setString(4, cleanComment);
                } else {
                    stmt.setNull(4, Types.NVARCHAR);
                }
                stmt.execute();
            } catch (SQLException procErr) {
                if (procErr.getErrorCode() != 2812 && procErr.getErrorCode() != 229) {
                    throw procErr;
                }
                String sql = "UPDATE dbo.Reviews SET rating = ?, comment = ? WHERE review_id = ? AND customer_id = ?";
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setByte(1, (byte) rating);
                    if (cleanComment != null) {
                        ps.setString(2, cleanComment);
                    } else {
                        ps.setNull(2, Types.NVARCHAR);
                    }
                    ps.setInt(3, reviewId);
                    ps.setInt(4, customerId);
                    if (ps.executeUpdate() == 0) {
                        throw new SQLException("Review does not exist or does not belong to this customer.", "S0000", 51072);
                    }
                }
            }
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                DBUtil.executeLocalNonQuery(
                        "EXEC dbo.UpdateCustomerReview @review_id = @p0, @customer_id = @p1, "
                                + "@rating = @p2, @comment = @p3;",
                        DBUtil.localIntParam(reviewId),
                        DBUtil.localIntParam(customerId),
                        DBUtil.localIntParam(rating),
                        DBUtil.localStringParam(cleanComment));
                return;
            }
            throw e;
        }
    }

    @Override
    public void deleteReview(int reviewId, int customerId) throws SQLException {
        try (Connection conn = DBUtil.getConnection()) {
            try (CallableStatement stmt = conn.prepareCall("{call dbo.DeleteCustomerReview(?,?)}")) {
                stmt.setInt(1, reviewId);
                stmt.setInt(2, customerId);
                stmt.execute();
            } catch (SQLException procErr) {
                if (procErr.getErrorCode() != 2812 && procErr.getErrorCode() != 229) {
                    throw procErr;
                }
                String sql = "DELETE FROM dbo.Reviews WHERE review_id = ? AND customer_id = ?";
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setInt(1, reviewId);
                    ps.setInt(2, customerId);
                    if (ps.executeUpdate() == 0) {
                        throw new SQLException("Review does not exist or does not belong to this customer.", "S0000", 51072);
                    }
                }
            }
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                DBUtil.executeLocalNonQuery(
                        "EXEC dbo.DeleteCustomerReview @review_id = @p0, @customer_id = @p1;",
                        DBUtil.localIntParam(reviewId),
                        DBUtil.localIntParam(customerId));
                return;
            }
            throw e;
        }
    }

    @Override
    public List<Reviews> findByCustomer(int customerId) throws SQLException {
        List<Reviews> list = new ArrayList<>();
        String sql = "SELECT r.ma_danh_gia, r.ma_lich_hen, r.ma_khach_hang, r.diem_danh_gia, r.nhan_xet, r.ngay_tao, "
                + "u.ho_ten AS customer_name, p.ten AS pet_name, p.loai_thu_cung AS pet_species, "
                + "a.loai_lich_hen, c.ten AS combo_name "
                + "FROM dbo.Reviews r "
                + "JOIN dbo.LichHen a ON a.ma_lich_hen = r.ma_lich_hen "
                + "JOIN dbo.TaiKhoan u ON u.ma_tai_khoan = r.ma_khach_hang "
                + "JOIN dbo.ThuCung p ON p.ma_thu_cung = a.ma_thu_cung "
                + "LEFT JOIN dbo.GoiDichVu c ON c.ma_goi_dich_vu = a.ma_goi_dich_vu "
                + "WHERE r.ma_khach_hang = ? "
                + "ORDER BY r.ngay_tao DESC, r.ma_danh_gia DESC";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, customerId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(mapReviewRow(rs));
                }
            }
            return list;
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                String localSql = sql.replace("WHERE r.ma_khach_hang = ?", "WHERE r.ma_khach_hang = @p0");
                for (String[] cols : DBUtil.queryLocalSql(localSql, DBUtil.localIntParam(customerId))) {
                    list.add(mapLocalReviewRow(cols));
                }
                return list;
            }
            throw e;
        }
    }

    @Override
    public List<Appointments> findReviewableAppointments(int customerId) throws SQLException {
        List<Appointments> list = new ArrayList<>();
        String sql = "SELECT a.ma_lich_hen, a.ma_khach_hang, a.ma_thu_cung, a.loai_lich_hen, a.ma_goi_dich_vu, "
                + "a.trang_thai, a.ngay_tao, a.cap_nhat_luc, a.tong_tien, "
                + "p.ten AS pet_name, p.loai_thu_cung AS pet_species, c.ten AS combo_name "
                + "FROM dbo.LichHen a "
                + "JOIN dbo.ThuCung p ON p.ma_thu_cung = a.ma_thu_cung "
                + "LEFT JOIN dbo.GoiDichVu c ON c.ma_goi_dich_vu = a.ma_goi_dich_vu "
                + "WHERE a.ma_khach_hang = ? AND a.trang_thai = 'COMPLETED' "
                + "  AND NOT EXISTS (SELECT 1 FROM dbo.Reviews r WHERE r.ma_lich_hen = a.ma_lich_hen) "
                + "ORDER BY a.cap_nhat_luc DESC, a.ma_lich_hen DESC";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, customerId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Appointments appt = new Appointments();
                    appt.setAppointmentId(rs.getInt("ma_lich_hen"));
                    appt.setCustomerId(rs.getInt("ma_khach_hang"));
                    appt.setPetId(rs.getInt("ma_thu_cung"));
                    appt.setAppointmentType(rs.getString("loai_lich_hen"));
                    int comboId = rs.getInt("ma_goi_dich_vu");
                    appt.setComboId(rs.wasNull() ? null : comboId);
                    appt.setStatus(rs.getString("trang_thai"));
                    Timestamp created = rs.getTimestamp("ngay_tao");
                    Timestamp updated = rs.getTimestamp("cap_nhat_luc");
                    appt.setCreatedAt(created != null ? created.toLocalDateTime() : null);
                    appt.setUpdatedAt(updated != null ? updated.toLocalDateTime() : null);
                    appt.setTotalAmount(rs.getBigDecimal("tong_tien"));
                    appt.setPetName(rs.getString("pet_name"));
                    appt.setPetSpecies(rs.getString("pet_species"));
                    appt.setComboName(rs.getString("combo_name"));
                    list.add(appt);
                }
            }
            return list;
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                String localSql = sql.replace("WHERE a.ma_khach_hang = ?", "WHERE a.ma_khach_hang = @p0");
                for (String[] cols : DBUtil.queryLocalSql(localSql, DBUtil.localIntParam(customerId))) {
                    Appointments appt = new Appointments();
                    appt.setAppointmentId(Integer.parseInt(cols[0]));
                    appt.setCustomerId(Integer.parseInt(cols[1]));
                    appt.setPetId(Integer.parseInt(cols[2]));
                    appt.setAppointmentType(cols[3]);
                    appt.setComboId(cols[4] != null && !cols[4].isEmpty() ? Integer.parseInt(cols[4]) : null);
                    appt.setStatus(cols[5]);
                    appt.setCreatedAt(DateUtil.parseLocalDateTime(cols[6]));
                    appt.setUpdatedAt(DateUtil.parseLocalDateTime(cols[7]));
                    appt.setTotalAmount(new BigDecimal(cols[8]));
                    appt.setPetName(cols[9]);
                    appt.setPetSpecies(cols[10]);
                    appt.setComboName(cols[11]);
                    list.add(appt);
                }
                return list;
            }
            throw e;
        }
    }

    @Override
    public List<Reviews> findRecentPublicReviews(int limit) throws SQLException {
        int safeLimit = Math.max(1, Math.min(limit, 20));
        List<Reviews> list = new ArrayList<>();
        String sql = "SELECT TOP (?) r.ma_danh_gia, r.ma_lich_hen, r.ma_khach_hang, r.diem_danh_gia, r.nhan_xet, r.ngay_tao, "
                + "u.ho_ten AS customer_name, p.ten AS pet_name, p.loai_thu_cung AS pet_species, "
                + "a.loai_lich_hen, c.ten AS combo_name "
                + "FROM dbo.Reviews r "
                + "JOIN dbo.LichHen a ON a.ma_lich_hen = r.ma_lich_hen "
                + "JOIN dbo.TaiKhoan u ON u.ma_tai_khoan = r.ma_khach_hang "
                + "JOIN dbo.ThuCung p ON p.ma_thu_cung = a.ma_thu_cung "
                + "LEFT JOIN dbo.GoiDichVu c ON c.ma_goi_dich_vu = a.ma_goi_dich_vu "
                + "ORDER BY r.ngay_tao DESC, r.ma_danh_gia DESC";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, safeLimit);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(mapReviewRow(rs));
                }
            }
            return list;
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                String localSql = sql.replace("TOP (?)", "TOP (@p0)");
                for (String[] cols : DBUtil.queryLocalSql(localSql, DBUtil.localIntParam(safeLimit))) {
                    list.add(mapLocalReviewRow(cols));
                }
                return list;
            }
            throw e;
        }
    }

    private Reviews mapReviewRow(ResultSet rs) throws SQLException {
        Reviews r = new Reviews();
        r.setReviewId(rs.getInt("ma_danh_gia"));
        r.setAppointmentId(rs.getInt("ma_lich_hen"));
        r.setCustomerId(rs.getInt("ma_khach_hang"));
        r.setRating(rs.getInt("diem_danh_gia"));
        r.setComment(rs.getString("nhan_xet"));
        Timestamp ts = rs.getTimestamp("ngay_tao");
        r.setCreatedAt(ts != null ? ts.toLocalDateTime() : null);
        r.setCustomerName(rs.getString("customer_name"));
        r.setPetName(rs.getString("pet_name"));
        r.setPetSpecies(rs.getString("pet_species"));
        r.setAppointmentType(rs.getString("loai_lich_hen"));
        String comboName = rs.getString("combo_name");
        if (comboName != null && !comboName.isBlank()) {
            r.setSummaryLabel(comboName);
        } else if (Appointments.TYPE_BOARDING.equals(r.getAppointmentType())) {
            r.setSummaryLabel("Lưu trú khách sạn thú cưng");
        } else {
            r.setSummaryLabel("Dịch vụ chăm sóc thú cưng");
        }
        return r;
    }

    private Reviews mapLocalReviewRow(String[] cols) {
        Reviews r = new Reviews();
        r.setReviewId(Integer.parseInt(cols[0]));
        r.setAppointmentId(Integer.parseInt(cols[1]));
        r.setCustomerId(Integer.parseInt(cols[2]));
        r.setRating(Integer.parseInt(cols[3]));
        r.setComment(cols[4]);
        r.setCreatedAt(DateUtil.parseLocalDateTime(cols[5]));
        r.setCustomerName(cols[6]);
        r.setPetName(cols[7]);
        r.setPetSpecies(cols[8]);
        r.setAppointmentType(cols[9]);
        String comboName = cols[10];
        if (comboName != null && !comboName.isBlank()) {
            r.setSummaryLabel(comboName);
        } else if (Appointments.TYPE_BOARDING.equals(r.getAppointmentType())) {
            r.setSummaryLabel("Lưu trú khách sạn thú cưng");
        } else {
            r.setSummaryLabel("Dịch vụ chăm sóc thú cưng");
        }
        return r;
    }
}
