package com.petcare.daos;

import com.petcare.models.Shifts;
import com.petcare.models.StaffOption;
import com.petcare.utils.DBUtil;
import com.petcare.utils.DateUtil;

import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

public class StaffDAOImpl implements StaffDAO {

    @Override
    public List<StaffOption> findActiveStaffForService(int serviceId) throws SQLException {
        List<StaffOption> staff = new ArrayList<>();
        try (Connection conn = DBUtil.getConnection()) {
            try (CallableStatement stmt = conn.prepareCall("{call dbo.ListActiveStaffForService(?)}")) {
                stmt.setInt(1, serviceId);
                try (ResultSet rs = stmt.executeQuery()) {
                    while (rs.next()) {
                        staff.add(new StaffOption(rs.getInt("ma_tai_khoan"), rs.getString("ho_ten")));
                    }
                }
                return staff;
            } catch (SQLException procErr) {
                if (procErr.getErrorCode() == 2812 || procErr.getErrorCode() == 229) {
                    String sql = "SELECT u.ma_tai_khoan, u.ho_ten FROM dbo.TaiKhoan u "
                            + "JOIN dbo.KyNangNhanVien sk ON sk.ma_nhan_vien = u.ma_tai_khoan "
                            + "WHERE sk.ma_dich_vu = ? AND u.vai_tro = 'STAFF' AND u.dang_hoat_dong = 1 "
                            + "ORDER BY u.ho_ten";
                    try (PreparedStatement ps = conn.prepareStatement(sql)) {
                        ps.setInt(1, serviceId);
                        try (ResultSet rs = ps.executeQuery()) {
                            while (rs.next()) {
                                staff.add(new StaffOption(rs.getInt("ma_tai_khoan"), rs.getString("ho_ten")));
                            }
                        }
                    }
                    return staff;
                }
                throw procErr;
            }
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                for (String[] cols : DBUtil.queryLocalSql(
                        "EXEC dbo.ListActiveStaffForService @service_id = @p0",
                        DBUtil.localIntParam(serviceId))) {
                    staff.add(new StaffOption(Integer.parseInt(cols[0]), cols[1]));
                }
                return staff;
            }
            throw e;
        }
    }

    @Override
    public List<Shifts> findUpcomingShifts(LocalDate fromDate, LocalDate toDate) throws SQLException {
        List<Shifts> shifts = queryUpcomingShifts(fromDate, toDate);
        if (shifts.isEmpty()) {
            ensureRollingShiftsBestEffort();
            shifts = queryUpcomingShifts(fromDate, toDate);
        }
        return shifts;
    }

    private void ensureRollingShiftsBestEffort() {
        try (Connection conn = DBUtil.getConnection();
             CallableStatement cs = conn.prepareCall("{call dbo.EnsureRollingStaffShifts(?)}")) {
            cs.setInt(1, 60);
            cs.execute();
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                try {
                    DBUtil.executeLocalNonQuery("EXEC dbo.EnsureRollingStaffShifts @days_ahead = 60;");
                } catch (SQLException ignored) {
                    // Best-effort top-up only.
                }
            }
        }
    }

    private List<Shifts> queryUpcomingShifts(LocalDate fromDate, LocalDate toDate) throws SQLException {
        List<Shifts> shifts = new ArrayList<>();
        String sql = "SELECT sh.ma_ca, sh.ma_nhan_vien, u.ho_ten, sh.ngay_lam_viec, sh.gio_bat_dau, sh.gio_ket_thuc "
                + "FROM dbo.CaLamViec sh "
                + "JOIN dbo.TaiKhoan u ON u.ma_tai_khoan = sh.ma_nhan_vien "
                + "WHERE u.vai_tro = 'STAFF' AND u.dang_hoat_dong = 1 AND sh.ngay_lam_viec BETWEEN ? AND ? "
                + "ORDER BY sh.ngay_lam_viec, sh.gio_bat_dau, u.ho_ten";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {
            stmt.setDate(1, Date.valueOf(fromDate));
            stmt.setDate(2, Date.valueOf(toDate));
            try (ResultSet rs = stmt.executeQuery()) {
                while (rs.next()) {
                    Shifts shift = new Shifts();
                    shift.setShiftId(rs.getInt("ma_ca"));
                    shift.setStaffId(rs.getInt("ma_nhan_vien"));
                    shift.setStaffName(rs.getString("ho_ten"));
                    shift.setWorkDate(rs.getDate("ngay_lam_viec").toLocalDate());
                    shift.setStartTime(rs.getTime("gio_bat_dau").toLocalTime());
                    shift.setEndTime(rs.getTime("gio_ket_thuc").toLocalTime());
                    shifts.add(shift);
                }
            }
            return shifts;
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                String localSql = "SELECT sh.ma_ca, sh.ma_nhan_vien, u.ho_ten, sh.ngay_lam_viec, sh.gio_bat_dau, sh.gio_ket_thuc "
                        + "FROM dbo.CaLamViec sh "
                        + "JOIN dbo.TaiKhoan u ON u.ma_tai_khoan = sh.ma_nhan_vien "
                        + "WHERE u.vai_tro = 'STAFF' AND u.dang_hoat_dong = 1 AND sh.ngay_lam_viec BETWEEN CONVERT(DATE, @p0) AND CONVERT(DATE, @p1) "
                        + "ORDER BY sh.ngay_lam_viec, sh.gio_bat_dau, u.ho_ten";
                for (String[] cols : DBUtil.queryLocalSql(localSql,
                        DBUtil.localLocalDateParam(fromDate), DBUtil.localLocalDateParam(toDate))) {
                    Shifts shift = new Shifts();
                    shift.setShiftId(Integer.parseInt(cols[0]));
                    shift.setStaffId(Integer.parseInt(cols[1]));
                    shift.setStaffName(cols[2]);
                    shift.setWorkDate(DateUtil.parseLocalDate(cols[3]));
                    shift.setStartTime(DateUtil.parseLocalTime(cols[4]));
                    shift.setEndTime(DateUtil.parseLocalTime(cols[5]));
                    shifts.add(shift);
                }
                return shifts;
            }
            // If SELECT on dbo.CaLamViec is denied on an older remote DB, return empty list gracefully.
            if (e.getErrorCode() == 229) {
                return shifts;
            }
            throw e;
        }
    }

    @Override
    public List<Shifts> findShiftsForStaff(int staffId, LocalDate fromDate, LocalDate toDate) throws SQLException {
        List<Shifts> shifts = new ArrayList<>();
        String sql = "SELECT sh.ma_ca, sh.ma_nhan_vien, u.ho_ten, sh.ngay_lam_viec, sh.gio_bat_dau, sh.gio_ket_thuc "
                + "FROM dbo.CaLamViec sh "
                + "JOIN dbo.TaiKhoan u ON u.ma_tai_khoan = sh.ma_nhan_vien "
                + "WHERE sh.ma_nhan_vien = ? AND sh.ngay_lam_viec BETWEEN ? AND ? "
                + "ORDER BY sh.ngay_lam_viec, sh.gio_bat_dau";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {
            stmt.setInt(1, staffId);
            stmt.setDate(2, Date.valueOf(fromDate));
            stmt.setDate(3, Date.valueOf(toDate));
            try (ResultSet rs = stmt.executeQuery()) {
                while (rs.next()) {
                    Shifts shift = new Shifts();
                    shift.setShiftId(rs.getInt("ma_ca"));
                    shift.setStaffId(rs.getInt("ma_nhan_vien"));
                    shift.setStaffName(rs.getString("ho_ten"));
                    shift.setWorkDate(rs.getDate("ngay_lam_viec").toLocalDate());
                    shift.setStartTime(rs.getTime("gio_bat_dau").toLocalTime());
                    shift.setEndTime(rs.getTime("gio_ket_thuc").toLocalTime());
                    shifts.add(shift);
                }
            }
            return shifts;
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                String localSql = "SELECT sh.ma_ca, sh.ma_nhan_vien, u.ho_ten, sh.ngay_lam_viec, sh.gio_bat_dau, sh.gio_ket_thuc "
                        + "FROM dbo.CaLamViec sh "
                        + "JOIN dbo.TaiKhoan u ON u.ma_tai_khoan = sh.ma_nhan_vien "
                        + "WHERE sh.ma_nhan_vien = @p0 AND sh.ngay_lam_viec BETWEEN CONVERT(DATE, @p1) AND CONVERT(DATE, @p2) "
                        + "ORDER BY sh.ngay_lam_viec, sh.gio_bat_dau";
                for (String[] cols : DBUtil.queryLocalSql(localSql,
                        DBUtil.localIntParam(staffId), DBUtil.localLocalDateParam(fromDate),
                        DBUtil.localLocalDateParam(toDate))) {
                    Shifts shift = new Shifts();
                    shift.setShiftId(Integer.parseInt(cols[0]));
                    shift.setStaffId(Integer.parseInt(cols[1]));
                    shift.setStaffName(cols[2]);
                    shift.setWorkDate(DateUtil.parseLocalDate(cols[3]));
                    shift.setStartTime(DateUtil.parseLocalTime(cols[4]));
                    shift.setEndTime(DateUtil.parseLocalTime(cols[5]));
                    shifts.add(shift);
                }
                return shifts;
            }
            if (e.getErrorCode() == 229) {
                return shifts;
            }
            throw e;
        }
    }
}
