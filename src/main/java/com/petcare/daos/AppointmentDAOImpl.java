package com.petcare.daos;

import com.microsoft.sqlserver.jdbc.SQLServerCallableStatement;
import com.microsoft.sqlserver.jdbc.SQLServerDataTable;
import com.petcare.models.AppointmentServices;
import com.petcare.models.Appointments;
import com.petcare.models.BoardingDetails;
import com.petcare.models.Reviews;
import com.petcare.models.ServiceBookingItem;
import com.petcare.utils.DBUtil;
import com.petcare.utils.DateUtil;

import java.math.BigDecimal;
import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.sql.Types;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class AppointmentDAOImpl implements AppointmentDAO {

    private static final String SELECT_APPOINTMENTS_BASE =
            "SELECT a.ma_lich_hen, a.ma_khach_hang, a.ma_thu_cung, a.loai_lich_hen, a.ma_goi_dich_vu, a.trang_thai, "
            + "a.ly_do_huy, a.ngay_tao, a.cap_nhat_luc, a.tien_tam_tinh, a.gia_goi_khi_dat, "
            + "a.tien_dieu_chinh, a.tong_tien, "
            + "p.ten AS pet_name, p.loai_thu_cung AS pet_species, c.ten AS combo_name, "
            + "ISNULL((SELECT SUM(pay.so_tien) FROM dbo.ThanhToan pay WHERE pay.ma_lich_hen = a.ma_lich_hen "
            + "        AND pay.loai_thanh_toan = 'CHARGE' AND pay.trang_thai = 'PAID'), 0) AS paid_amount, "
            + "ISNULL((SELECT SUM(pay.so_tien) FROM dbo.ThanhToan pay WHERE pay.ma_lich_hen = a.ma_lich_hen "
            + "        AND pay.loai_thanh_toan = 'CHARGE' AND pay.trang_thai = 'PENDING'), 0) AS pending_amount, "
            + "ISNULL((SELECT SUM(pay.so_tien) FROM dbo.ThanhToan pay WHERE pay.ma_lich_hen = a.ma_lich_hen "
            + "        AND pay.loai_thanh_toan = 'REFUND' AND pay.trang_thai = 'PAID'), 0) AS refunded_amount, "
            + "r.ma_danh_gia, r.diem_danh_gia, r.nhan_xet AS nhan_xet_danh_gia, r.ngay_tao AS danh_gia_luc "
            + "FROM dbo.LichHen a "
            + "JOIN dbo.ThuCung p ON p.ma_thu_cung = a.ma_thu_cung "
            + "LEFT JOIN dbo.GoiDichVu c ON c.ma_goi_dich_vu = a.ma_goi_dich_vu "
            + "LEFT JOIN dbo.Reviews r ON r.ma_lich_hen = a.ma_lich_hen ";

    private static final String SELECT_SERVICE_LINES_BY_CUSTOMER =
            "SELECT s.ma_lich_hen, s.ma_dich_vu, s.ma_nhan_vien, s.bat_dau_du_kien, s.ket_thuc_du_kien, "
            + "s.gia_khi_dat, s.trang_thai_chi_tiet, svc.ten AS service_name, svc.nhom_dich_vu AS service_category, "
            + "u.ho_ten AS staff_name "
            + "FROM dbo.ChiTietLichHen s "
            + "JOIN dbo.LichHen a ON a.ma_lich_hen = s.ma_lich_hen "
            + "JOIN dbo.DichVu svc ON svc.ma_dich_vu = s.ma_dich_vu "
            + "JOIN dbo.TaiKhoan u ON u.ma_tai_khoan = s.ma_nhan_vien "
            + "WHERE a.ma_khach_hang = ? "
            + "ORDER BY s.ma_lich_hen, s.bat_dau_du_kien, s.ma_dich_vu";

    private static final String SELECT_BOARDING_BY_CUSTOMER =
            "SELECT b.ma_lich_hen, b.ma_phong, b.ngay_nhan_phong, b.ngay_tra_phong, b.gia_moi_ngay_khi_dat, "
            + "b.nhan_phong_thuc_te, b.tra_phong_thuc_te, rm.ky_hieu_phong, rm.loai_phong "
            + "FROM dbo.BoardingDetails b "
            + "JOIN dbo.LichHen a ON a.ma_lich_hen = b.ma_lich_hen "
            + "JOIN dbo.PhongLuuTru rm ON rm.ma_phong = b.ma_phong "
            + "WHERE a.ma_khach_hang = ?";

    @Override
    public int bookService(int customerId, int petId, int serviceId, int staffId,
                           Timestamp scheduledStart, Timestamp scheduledEnd) throws SQLException {
        List<ServiceBookingItem> items = List.of(
                new ServiceBookingItem(serviceId, staffId,
                        scheduledStart.toLocalDateTime(), scheduledEnd.toLocalDateTime()));
        return bookServices(customerId, petId, items, null);
    }

    @Override
    public int bookServices(int customerId, int petId, List<ServiceBookingItem> items, Integer comboId)
            throws SQLException {
        SQLServerDataTable tvp = new SQLServerDataTable();
        tvp.addColumnMetadata("service_id", Types.INTEGER);
        tvp.addColumnMetadata("staff_id", Types.INTEGER);
        tvp.addColumnMetadata("scheduled_start", Types.TIMESTAMP);
        tvp.addColumnMetadata("scheduled_end", Types.TIMESTAMP);
        for (ServiceBookingItem item : items) {
            tvp.addRow(item.getServiceId(), item.getStaffId(),
                    Timestamp.valueOf(item.getScheduledStart()),
                    Timestamp.valueOf(item.getScheduledEnd()));
        }

        try (Connection conn = DBUtil.getConnection();
             CallableStatement stmt = conn.prepareCall("{call dbo.BookServiceAppointment(?,?,?,?,?)}")) {
            stmt.setInt(1, customerId);
            stmt.setInt(2, petId);
            ((SQLServerCallableStatement) stmt).setStructured(3, "dbo.ServiceBookingItems", tvp);
            if (comboId != null) {
                stmt.setInt(4, comboId);
            } else {
                stmt.setNull(4, Types.INTEGER);
            }
            stmt.registerOutParameter(5, Types.INTEGER);
            stmt.execute();
            return stmt.getInt(5);
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                return bookServicesLocal(customerId, petId, items, comboId);
            }
            throw e;
        }
    }

    private int bookServicesLocal(int customerId, int petId, List<ServiceBookingItem> items, Integer comboId)
            throws SQLException {
        StringBuilder sql = new StringBuilder("DECLARE @items dbo.ServiceBookingItems; ");
        List<String> params = new ArrayList<>();
        params.add(DBUtil.localIntParam(customerId));
        params.add(DBUtil.localIntParam(petId));
        params.add(DBUtil.localNullableIntParam(comboId));

        int pIdx = 3;
        for (ServiceBookingItem item : items) {
            sql.append("INSERT INTO @items(service_id, staff_id, scheduled_start, scheduled_end) VALUES (")
                    .append("@p").append(pIdx++).append(", ")
                    .append("@p").append(pIdx++).append(", ")
                    .append("CONVERT(DATETIME2, @p").append(pIdx++).append("), ")
                    .append("CONVERT(DATETIME2, @p").append(pIdx++).append(")); ");
            params.add(DBUtil.localIntParam(item.getServiceId()));
            params.add(DBUtil.localIntParam(item.getStaffId()));
            params.add(DBUtil.localLocalDateTimeParam(item.getScheduledStart()));
            params.add(DBUtil.localLocalDateTimeParam(item.getScheduledEnd()));
        }
        sql.append("DECLARE @aid INT; ")
                .append("EXEC dbo.BookServiceAppointment @customer_id = @p0, @pet_id = @p1, ")
                .append("@items = @items, @combo_id = @p2, @appointment_id = @aid OUTPUT; ")
                .append("SELECT @aid;");

        return DBUtil.executeLocalScalarInt(sql.toString(), params.toArray(new String[0]));
    }

    @Override
    public int bookBoarding(int customerId, int petId, int roomId, LocalDate checkInDate, LocalDate checkOutDate)
            throws SQLException {
        try (Connection conn = DBUtil.getConnection();
             CallableStatement stmt = conn.prepareCall("{call dbo.BookBoardingAppointment(?,?,?,?,?,?)}")) {
            stmt.setInt(1, customerId);
            stmt.setInt(2, petId);
            stmt.setInt(3, roomId);
            stmt.setDate(4, Date.valueOf(checkInDate));
            stmt.setDate(5, Date.valueOf(checkOutDate));
            stmt.registerOutParameter(6, Types.INTEGER);
            stmt.execute();
            return stmt.getInt(6);
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                return DBUtil.executeLocalScalarInt(
                        "DECLARE @aid INT, @dIn DATE = CONVERT(DATE, @p3), @dOut DATE = CONVERT(DATE, @p4); "
                        + "EXEC dbo.BookBoardingAppointment @customer_id = @p0, @pet_id = @p1, @room_id = @p2, "
                        + "@check_in_date = @dIn, @check_out_date = @dOut, "
                        + "@appointment_id = @aid OUTPUT; "
                        + "SELECT @aid;",
                        DBUtil.localIntParam(customerId),
                        DBUtil.localIntParam(petId),
                        DBUtil.localIntParam(roomId),
                        DBUtil.localLocalDateParam(checkInDate),
                        DBUtil.localLocalDateParam(checkOutDate));
            }
            throw e;
        }
    }

    @Override
    public List<Appointments> findByCustomer(int customerId, String statusFilter, String typeFilter)
            throws SQLException {
        boolean hasStatus = statusFilter != null && !statusFilter.isBlank() && !"ALL".equalsIgnoreCase(statusFilter);
        boolean hasType = typeFilter != null && !typeFilter.isBlank() && !"ALL".equalsIgnoreCase(typeFilter);

        Map<Integer, Appointments> map = new LinkedHashMap<>();
        try (Connection conn = DBUtil.getConnection()) {
            StringBuilder sql = new StringBuilder(SELECT_APPOINTMENTS_BASE).append("WHERE a.ma_khach_hang = ?");
            if (hasStatus) {
                sql.append(" AND a.trang_thai = ?");
            }
            if (hasType) {
                sql.append(" AND a.loai_lich_hen = ?");
            }
            sql.append(" ORDER BY a.ngay_tao DESC, a.ma_lich_hen DESC");

            try (PreparedStatement ps = conn.prepareStatement(sql.toString())) {
                int idx = 1;
                ps.setInt(idx++, customerId);
                if (hasStatus) {
                    ps.setString(idx++, statusFilter.trim().toUpperCase());
                }
                if (hasType) {
                    ps.setString(idx++, typeFilter.trim().toUpperCase());
                }
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        Appointments appt = mapAppointmentRow(rs);
                        map.put(appt.getAppointmentId(), appt);
                    }
                }
            }
            if (!map.isEmpty()) {
                attachServiceLinesJdbc(conn, customerId, map);
                attachBoardingDetailsJdbc(conn, customerId, map);
            }
            return new ArrayList<>(map.values());
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                return findByCustomerLocal(customerId, hasStatus ? statusFilter.trim().toUpperCase() : null,
                        hasType ? typeFilter.trim().toUpperCase() : null);
            }
            throw e;
        }
    }

    @Override
    public Appointments findDetailByIdForCustomer(int appointmentId, int customerId) throws SQLException {
        Map<Integer, Appointments> map = new LinkedHashMap<>();
        String sql = SELECT_APPOINTMENTS_BASE + "WHERE a.ma_lich_hen = ? AND a.ma_khach_hang = ?";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, appointmentId);
            ps.setInt(2, customerId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    return null;
                }
                Appointments appt = mapAppointmentRow(rs);
                map.put(appt.getAppointmentId(), appt);
            }
            attachServiceLinesJdbc(conn, customerId, map);
            attachBoardingDetailsJdbc(conn, customerId, map);
            return map.get(appointmentId);
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                String localSql = SELECT_APPOINTMENTS_BASE + "WHERE a.ma_lich_hen = @p0 AND a.ma_khach_hang = @p1";
                List<String[]> rows = DBUtil.queryLocalSql(localSql,
                        DBUtil.localIntParam(appointmentId), DBUtil.localIntParam(customerId));
                if (rows.isEmpty()) {
                    return null;
                }
                Appointments appt = mapLocalAppointmentRow(rows.get(0));
                map.put(appt.getAppointmentId(), appt);
                attachDetailsLocal(customerId, map);
                return map.get(appointmentId);
            }
            throw e;
        }
    }

    @Override
    public void cancelAppointment(int appointmentId, String cancelReason) throws SQLException {
        try (Connection conn = DBUtil.getConnection();
             CallableStatement stmt = conn.prepareCall("{call dbo.SetAppointmentStatus(?,?,?)}")) {
            stmt.setInt(1, appointmentId);
            stmt.setString(2, Appointments.STATUS_CANCELLED);
            stmt.setString(3, cancelReason);
            stmt.execute();
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                DBUtil.executeLocalNonQuery(
                        "EXEC dbo.SetAppointmentStatus @appointment_id = @p0, @status = 'CANCELLED', @cancel_reason = @p1;",
                        DBUtil.localIntParam(appointmentId),
                        DBUtil.localStringParam(cancelReason));
                return;
            }
            throw e;
        }
    }

    private List<Appointments> findByCustomerLocal(int customerId, String statusFilter, String typeFilter)
            throws SQLException {
        StringBuilder sql = new StringBuilder(SELECT_APPOINTMENTS_BASE).append("WHERE a.ma_khach_hang = @p0");
        List<String> params = new ArrayList<>();
        params.add(DBUtil.localIntParam(customerId));
        int idx = 1;
        if (statusFilter != null) {
            sql.append(" AND a.trang_thai = @p").append(idx++);
            params.add(DBUtil.localStringParam(statusFilter));
        }
        if (typeFilter != null) {
            sql.append(" AND a.loai_lich_hen = @p").append(idx++);
            params.add(DBUtil.localStringParam(typeFilter));
        }
        sql.append(" ORDER BY a.ngay_tao DESC, a.ma_lich_hen DESC");

        Map<Integer, Appointments> map = new LinkedHashMap<>();
        for (String[] cols : DBUtil.queryLocalSql(sql.toString(), params.toArray(new String[0]))) {
            Appointments appt = mapLocalAppointmentRow(cols);
            map.put(appt.getAppointmentId(), appt);
        }
        if (!map.isEmpty()) {
            attachDetailsLocal(customerId, map);
        }
        return new ArrayList<>(map.values());
    }

    private void attachServiceLinesJdbc(Connection conn, int customerId, Map<Integer, Appointments> map)
            throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(SELECT_SERVICE_LINES_BY_CUSTOMER)) {
            ps.setInt(1, customerId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Appointments appt = map.get(rs.getInt("ma_lich_hen"));
                    if (appt == null) {
                        continue;
                    }
                    AppointmentServices line = new AppointmentServices();
                    line.setAppointmentId(rs.getInt("ma_lich_hen"));
                    line.setServiceId(rs.getInt("ma_dich_vu"));
                    line.setStaffId(rs.getInt("ma_nhan_vien"));
                    Timestamp startTs = rs.getTimestamp("bat_dau_du_kien");
                    Timestamp endTs = rs.getTimestamp("ket_thuc_du_kien");
                    line.setScheduledStart(startTs != null ? startTs.toLocalDateTime() : null);
                    line.setScheduledEnd(endTs != null ? endTs.toLocalDateTime() : null);
                    line.setPriceAtBooking(rs.getBigDecimal("gia_khi_dat"));
                    line.setLineStatus(rs.getString("trang_thai_chi_tiet"));
                    line.setServiceName(rs.getString("service_name"));
                    line.setServiceCategory(rs.getString("service_category"));
                    line.setStaffName(rs.getString("staff_name"));
                    appt.getServiceLines().add(line);
                }
            }
        }
    }

    private void attachBoardingDetailsJdbc(Connection conn, int customerId, Map<Integer, Appointments> map)
            throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(SELECT_BOARDING_BY_CUSTOMER)) {
            ps.setInt(1, customerId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Appointments appt = map.get(rs.getInt("ma_lich_hen"));
                    if (appt == null) {
                        continue;
                    }
                    BoardingDetails detail = new BoardingDetails();
                    detail.setAppointmentId(rs.getInt("ma_lich_hen"));
                    detail.setRoomId(rs.getInt("ma_phong"));
                    detail.setCheckInDate(rs.getDate("ngay_nhan_phong").toLocalDate());
                    detail.setCheckOutDate(rs.getDate("ngay_tra_phong").toLocalDate());
                    detail.setDailyRateAtBooking(rs.getBigDecimal("gia_moi_ngay_khi_dat"));
                    Timestamp actualIn = rs.getTimestamp("nhan_phong_thuc_te");
                    Timestamp actualOut = rs.getTimestamp("tra_phong_thuc_te");
                    detail.setActualCheckIn(actualIn != null ? actualIn.toLocalDateTime() : null);
                    detail.setActualCheckOut(actualOut != null ? actualOut.toLocalDateTime() : null);
                    detail.setRoomCode(rs.getString("ky_hieu_phong"));
                    detail.setRoomType(rs.getString("loai_phong"));
                    appt.setBoardingDetail(detail);
                }
            }
        }
    }

    private void attachDetailsLocal(int customerId, Map<Integer, Appointments> map) throws SQLException {
        String svcSql = SELECT_SERVICE_LINES_BY_CUSTOMER.replace("WHERE a.ma_khach_hang = ?", "WHERE a.ma_khach_hang = @p0");
        for (String[] cols : DBUtil.queryLocalSql(svcSql, DBUtil.localIntParam(customerId))) {
            int apptId = Integer.parseInt(cols[0]);
            Appointments appt = map.get(apptId);
            if (appt == null) {
                continue;
            }
            AppointmentServices line = new AppointmentServices();
            line.setAppointmentId(apptId);
            line.setServiceId(Integer.parseInt(cols[1]));
            line.setStaffId(Integer.parseInt(cols[2]));
            line.setScheduledStart(DateUtil.parseLocalDateTime(cols[3]));
            line.setScheduledEnd(DateUtil.parseLocalDateTime(cols[4]));
            line.setPriceAtBooking(new BigDecimal(cols[5]));
            line.setLineStatus(cols[6]);
            line.setServiceName(cols[7]);
            line.setServiceCategory(cols[8]);
            line.setStaffName(cols[9]);
            appt.getServiceLines().add(line);
        }

        String boardSql = SELECT_BOARDING_BY_CUSTOMER.replace("WHERE a.ma_khach_hang = ?", "WHERE a.ma_khach_hang = @p0");
        for (String[] cols : DBUtil.queryLocalSql(boardSql, DBUtil.localIntParam(customerId))) {
            int apptId = Integer.parseInt(cols[0]);
            Appointments appt = map.get(apptId);
            if (appt == null) {
                continue;
            }
            BoardingDetails detail = new BoardingDetails();
            detail.setAppointmentId(apptId);
            detail.setRoomId(Integer.parseInt(cols[1]));
            detail.setCheckInDate(DateUtil.parseLocalDate(cols[2]));
            detail.setCheckOutDate(DateUtil.parseLocalDate(cols[3]));
            detail.setDailyRateAtBooking(new BigDecimal(cols[4]));
            detail.setActualCheckIn(DateUtil.parseLocalDateTime(cols[5]));
            detail.setActualCheckOut(DateUtil.parseLocalDateTime(cols[6]));
            detail.setRoomCode(cols[7]);
            detail.setRoomType(cols[8]);
            appt.setBoardingDetail(detail);
        }
    }

    private Appointments mapAppointmentRow(ResultSet rs) throws SQLException {
        Appointments appt = new Appointments();
        appt.setAppointmentId(rs.getInt("ma_lich_hen"));
        appt.setCustomerId(rs.getInt("ma_khach_hang"));
        appt.setPetId(rs.getInt("ma_thu_cung"));
        appt.setAppointmentType(rs.getString("loai_lich_hen"));
        int comboId = rs.getInt("ma_goi_dich_vu");
        appt.setComboId(rs.wasNull() ? null : comboId);
        appt.setStatus(rs.getString("trang_thai"));
        appt.setCancelReason(rs.getString("ly_do_huy"));
        Timestamp created = rs.getTimestamp("ngay_tao");
        Timestamp updated = rs.getTimestamp("cap_nhat_luc");
        appt.setCreatedAt(created != null ? created.toLocalDateTime() : null);
        appt.setUpdatedAt(updated != null ? updated.toLocalDateTime() : null);
        appt.setSubtotalAmount(rs.getBigDecimal("tien_tam_tinh"));
        appt.setComboPriceAtBooking(rs.getBigDecimal("gia_goi_khi_dat"));
        appt.setAdjustmentAmount(rs.getBigDecimal("tien_dieu_chinh"));
        appt.setTotalAmount(rs.getBigDecimal("tong_tien"));
        appt.setPetName(rs.getString("pet_name"));
        appt.setPetSpecies(rs.getString("pet_species"));
        appt.setComboName(rs.getString("combo_name"));
        appt.setPaidAmount(rs.getBigDecimal("paid_amount"));
        appt.setPendingAmount(rs.getBigDecimal("pending_amount"));
        appt.setRefundedAmount(rs.getBigDecimal("refunded_amount"));

        int reviewId = rs.getInt("ma_danh_gia");
        if (!rs.wasNull()) {
            Reviews review = new Reviews();
            review.setReviewId(reviewId);
            review.setAppointmentId(appt.getAppointmentId());
            review.setCustomerId(appt.getCustomerId());
            review.setRating(rs.getInt("diem_danh_gia"));
            review.setComment(rs.getString("nhan_xet_danh_gia"));
            Timestamp revTs = rs.getTimestamp("danh_gia_luc");
            review.setCreatedAt(revTs != null ? revTs.toLocalDateTime() : null);
            appt.setReview(review);
        }
        return appt;
    }

    private Appointments mapLocalAppointmentRow(String[] cols) {
        Appointments appt = new Appointments();
        appt.setAppointmentId(Integer.parseInt(cols[0]));
        appt.setCustomerId(Integer.parseInt(cols[1]));
        appt.setPetId(Integer.parseInt(cols[2]));
        appt.setAppointmentType(cols[3]);
        appt.setComboId(cols[4] != null && !cols[4].isEmpty() ? Integer.parseInt(cols[4]) : null);
        appt.setStatus(cols[5]);
        appt.setCancelReason(cols[6]);
        appt.setCreatedAt(DateUtil.parseLocalDateTime(cols[7]));
        appt.setUpdatedAt(DateUtil.parseLocalDateTime(cols[8]));
        appt.setSubtotalAmount(parseDecimal(cols[9]));
        appt.setComboPriceAtBooking(cols[10] != null && !cols[10].isEmpty() ? new BigDecimal(cols[10]) : null);
        appt.setAdjustmentAmount(parseDecimal(cols[11]));
        appt.setTotalAmount(parseDecimal(cols[12]));
        appt.setPetName(cols[13]);
        appt.setPetSpecies(cols[14]);
        appt.setComboName(cols[15]);
        appt.setPaidAmount(parseDecimal(cols[16]));
        appt.setPendingAmount(parseDecimal(cols[17]));
        appt.setRefundedAmount(parseDecimal(cols[18]));
        if (cols[19] != null && !cols[19].isEmpty()) {
            Reviews review = new Reviews();
            review.setReviewId(Integer.parseInt(cols[19]));
            review.setAppointmentId(appt.getAppointmentId());
            review.setCustomerId(appt.getCustomerId());
            review.setRating(Integer.parseInt(cols[20]));
            review.setComment(cols[21]);
            review.setCreatedAt(DateUtil.parseLocalDateTime(cols[22]));
            appt.setReview(review);
        }
        return appt;
    }

    private BigDecimal parseDecimal(String raw) {
        return (raw == null || raw.isBlank()) ? BigDecimal.ZERO : new BigDecimal(raw);
    }

    @Override
    public void setStatus(int appointmentId, String status, String cancelReason) throws SQLException {
        try (Connection conn = DBUtil.getConnection();
             CallableStatement stmt = conn.prepareCall("{call dbo.SetAppointmentStatus(?,?,?)}")) {
            stmt.setInt(1, appointmentId);
            stmt.setString(2, status);
            if (cancelReason != null) {
                stmt.setString(3, cancelReason);
            } else {
                stmt.setNull(3, Types.NVARCHAR);
            }
            stmt.execute();
        }
    }

    @Override
    public List<AppointmentServices> findServiceLinesByStaff(int staffId, LocalDate fromDate, LocalDate toDate)
            throws SQLException {
        List<AppointmentServices> lines = new ArrayList<>();
        String sql = "SELECT s.ma_lich_hen, s.ma_dich_vu, s.ma_nhan_vien, s.bat_dau_du_kien, s.ket_thuc_du_kien, "
                + "s.gia_khi_dat, s.trang_thai_chi_tiet, svc.ten AS service_name, svc.nhom_dich_vu AS service_category, "
                + "u.ho_ten AS staff_name, a.trang_thai AS appointment_status, "
                + "cust.ho_ten AS customer_name, cust.so_dien_thoai AS customer_phone, p.ten AS pet_name, p.loai_thu_cung AS pet_species,p.giong AS pet_breed,p.ghi_chu_suc_khoe "
                + "FROM dbo.ChiTietLichHen s "
                + "JOIN dbo.LichHen a ON a.ma_lich_hen = s.ma_lich_hen "
                + "JOIN dbo.DichVu svc ON svc.ma_dich_vu = s.ma_dich_vu "
                + "JOIN dbo.TaiKhoan u ON u.ma_tai_khoan = s.ma_nhan_vien "
                + "JOIN dbo.TaiKhoan cust ON cust.ma_tai_khoan = a.ma_khach_hang "
                + "JOIN dbo.ThuCung p ON p.ma_thu_cung = a.ma_thu_cung "
                + "WHERE s.ma_nhan_vien = ? AND CAST(s.bat_dau_du_kien AS DATE) BETWEEN ? AND ? "
                + "ORDER BY s.bat_dau_du_kien";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, staffId);
            ps.setDate(2, Date.valueOf(fromDate));
            ps.setDate(3, Date.valueOf(toDate));
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    AppointmentServices line = new AppointmentServices();
                    line.setAppointmentId(rs.getInt("ma_lich_hen"));
                    line.setServiceId(rs.getInt("ma_dich_vu"));
                    line.setStaffId(rs.getInt("ma_nhan_vien"));
                    Timestamp startTs = rs.getTimestamp("bat_dau_du_kien");
                    Timestamp endTs = rs.getTimestamp("ket_thuc_du_kien");
                    line.setScheduledStart(startTs != null ? startTs.toLocalDateTime() : null);
                    line.setScheduledEnd(endTs != null ? endTs.toLocalDateTime() : null);
                    line.setPriceAtBooking(rs.getBigDecimal("gia_khi_dat"));
                    line.setLineStatus(rs.getString("trang_thai_chi_tiet"));
                    line.setServiceName(rs.getString("service_name"));
                    line.setServiceCategory(rs.getString("service_category"));
                    line.setStaffName(rs.getString("staff_name"));
                    line.setAppointmentStatus(rs.getString("appointment_status"));
                    line.setCustomerName(rs.getString("customer_name"));
                    line.setCustomerPhone(rs.getString("customer_phone"));
                    line.setPetName(rs.getString("pet_name"));
                    line.setPetSpecies(rs.getString("pet_species"));
                    line.setPetBreed(rs.getString("pet_breed"));
                    line.setMedicalNotes(rs.getString("ghi_chu_suc_khoe"));
                    lines.add(line);
                }
            }
        }
        return lines;
    }

    @Override
    public boolean isSoleStaffOnAppointment(int appointmentId, int staffId) throws SQLException {
        String sql = "SELECT COUNT(CASE WHEN ma_nhan_vien = ? THEN 1 END) AS mine, "
                + "COUNT(CASE WHEN ma_nhan_vien <> ? THEN 1 END) AS others "
                + "FROM dbo.ChiTietLichHen WHERE ma_lich_hen = ?";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, staffId);
            ps.setInt(2, staffId);
            ps.setInt(3, appointmentId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    return false;
                }
                return rs.getInt("mine") > 0 && rs.getInt("others") == 0;
            }
        }
    }
}
