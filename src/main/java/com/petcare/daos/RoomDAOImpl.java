package com.petcare.daos;

import com.petcare.models.Rooms;
import com.petcare.utils.DBUtil;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

public class RoomDAOImpl implements RoomDAO {
    @Override
    public Stay overlappingStay(int owner, int pet, LocalDate in, LocalDate out) throws SQLException {
        String sql = """
                SELECT TOP 1 a.ma_lich_hen,p.ten,r.ky_hieu_phong,b.ngay_nhan_phong,b.ngay_tra_phong,a.trang_thai
                FROM dbo.BoardingDetails b JOIN dbo.LichHen a ON a.ma_lich_hen=b.ma_lich_hen
                JOIN dbo.ThuCung p ON p.ma_thu_cung=a.ma_thu_cung AND p.ma_chu_so_huu=a.ma_khach_hang
                JOIN dbo.PhongLuuTru r ON r.ma_phong=b.ma_phong
                WHERE a.ma_khach_hang=? AND a.ma_thu_cung=?
                  AND a.trang_thai IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS')
                  AND b.ngay_nhan_phong < ? AND b.ngay_tra_phong > ?
                ORDER BY b.ngay_nhan_phong, a.ma_lich_hen
                """;
        try (Connection c=DBUtil.getConnection(); PreparedStatement s=c.prepareStatement(sql)) {
            s.setInt(1,owner);
            s.setInt(2,pet);
            s.setDate(3,Date.valueOf(out));
            s.setDate(4,Date.valueOf(in));
            try (ResultSet r=s.executeQuery()) {
                return r.next() ? new Stay(r.getInt(1), r.getString(2), r.getString(3),
                        r.getDate(4).toLocalDate(), r.getDate(5).toLocalDate(), r.getString(6)) : null;
            }
        }
    }

    @Override
    public ServiceConflict overlappingService(int owner, int pet, LocalDate in, LocalDate out) throws SQLException {
        String sql = """
                SELECT TOP 1 a.ma_lich_hen,p.ten,d.ten,s.bat_dau_du_kien,s.ket_thuc_du_kien
                FROM dbo.LichHen a JOIN dbo.ChiTietLichHen s ON s.ma_lich_hen=a.ma_lich_hen
                JOIN dbo.ThuCung p ON p.ma_thu_cung=a.ma_thu_cung AND p.ma_chu_so_huu=a.ma_khach_hang
                JOIN dbo.DichVu d ON d.ma_dich_vu=s.ma_dich_vu
                WHERE a.ma_khach_hang=? AND a.ma_thu_cung=?
                  AND a.trang_thai IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS')
                  AND s.trang_thai_chi_tiet<>'CANCELLED'
                  AND s.bat_dau_du_kien<? AND s.ket_thuc_du_kien>?
                ORDER BY s.bat_dau_du_kien
                """;
        try (Connection c=DBUtil.getConnection(); PreparedStatement s=c.prepareStatement(sql)) {
            s.setInt(1,owner);
            s.setInt(2,pet);
            s.setDate(3,Date.valueOf(out));
            s.setDate(4,Date.valueOf(in));
            try (ResultSet r=s.executeQuery()) {
                return r.next() ? new ServiceConflict(r.getInt(1),r.getString(2),r.getString(3),
                        r.getTimestamp(4).toLocalDateTime(),r.getTimestamp(5).toLocalDateTime()) : null;
            }
        }
    }

    @Override
    public Stay overlappingStay(int owner, int pet, LocalDate in, LocalDate out) throws SQLException {
        String sql = """
                SELECT TOP 1 a.ma_lich_hen,p.ten,r.ky_hieu_phong,b.ngay_nhan_phong,b.ngay_tra_phong,a.trang_thai
                FROM dbo.BoardingDetails b JOIN dbo.LichHen a ON a.ma_lich_hen=b.ma_lich_hen
                JOIN dbo.ThuCung p ON p.ma_thu_cung=a.ma_thu_cung AND p.ma_chu_so_huu=a.ma_khach_hang
                JOIN dbo.PhongLuuTru r ON r.ma_phong=b.ma_phong
                WHERE a.ma_khach_hang=? AND a.ma_thu_cung=?
                  AND a.trang_thai IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS')
                  AND b.ngay_nhan_phong < ? AND b.ngay_tra_phong > ?
                ORDER BY b.ngay_nhan_phong, a.ma_lich_hen
                """;
        try (Connection c = DBUtil.getConnection(); PreparedStatement s = c.prepareStatement(sql)) {
            s.setInt(1, owner);
            s.setInt(2, pet);
            s.setDate(3, Date.valueOf(out));
            s.setDate(4, Date.valueOf(in));
            try (ResultSet r = s.executeQuery()) {
                return r.next() ? new Stay(r.getInt(1), r.getString(2), r.getString(3),
                        r.getDate(4).toLocalDate(), r.getDate(5).toLocalDate(), r.getString(6)) : null;
            }
        }
    }

    @Override
    public ServiceConflict overlappingService(int owner, int pet, LocalDate in, LocalDate out) throws SQLException {
        String sql = """
                SELECT TOP 1 a.ma_lich_hen,p.ten,d.ten,s.bat_dau_du_kien,s.ket_thuc_du_kien
                FROM dbo.LichHen a JOIN dbo.ChiTietLichHen s ON s.ma_lich_hen=a.ma_lich_hen
                JOIN dbo.ThuCung p ON p.ma_thu_cung=a.ma_thu_cung AND p.ma_chu_so_huu=a.ma_khach_hang
                JOIN dbo.DichVu d ON d.ma_dich_vu=s.ma_dich_vu
                WHERE a.ma_khach_hang=? AND a.ma_thu_cung=?
                  AND a.trang_thai IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS')
                  AND s.trang_thai_chi_tiet<>'CANCELLED'
                  AND s.bat_dau_du_kien<? AND s.ket_thuc_du_kien>?
                ORDER BY s.bat_dau_du_kien
                """;
        try (Connection c = DBUtil.getConnection(); PreparedStatement s = c.prepareStatement(sql)) {
            s.setInt(1, owner);
            s.setInt(2, pet);
            s.setDate(3, Date.valueOf(out));
            s.setDate(4, Date.valueOf(in));
            try (ResultSet r = s.executeQuery()) {
                return r.next() ? new ServiceConflict(r.getInt(1), r.getString(2), r.getString(3),
                        r.getTimestamp(4).toLocalDateTime(), r.getTimestamp(5).toLocalDateTime()) : null;
            }
        }
    }

    private Rooms mapRow(ResultSet rs) throws SQLException {
        Rooms room = new Rooms();
        room.setRoomId(rs.getInt("ma_phong"));
        room.setRoomCode(rs.getString("ky_hieu_phong"));
        room.setRoomType(rs.getString("loai_phong"));
        room.setDailyRate(rs.getBigDecimal("gia_moi_ngay"));
        room.setStatus(rs.getString("trang_thai"));
        return room;
    }

    private Rooms mapLocalRow(String[] cols) {
        Rooms room = new Rooms();
        room.setRoomId(Integer.parseInt(cols[0]));
        room.setRoomCode(cols[1]);
        room.setRoomType(cols[2]);
        room.setDailyRate(new BigDecimal(cols[3]));
        room.setStatus(cols[4]);
        return room;
    }

    @Override
    public List<Rooms> findBookableRooms() throws SQLException {
        List<Rooms> rooms = new ArrayList<>();
        String sql = "SELECT ma_phong, ky_hieu_phong, loai_phong, gia_moi_ngay, trang_thai "
                + "FROM dbo.PhongLuuTru WHERE trang_thai <> 'MAINTENANCE' ORDER BY gia_moi_ngay, ky_hieu_phong";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql);
             ResultSet rs = stmt.executeQuery()) {
            while (rs.next()) {
                rooms.add(mapRow(rs));
            }
            return rooms;
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                for (String[] cols : DBUtil.queryLocalSql(sql)) {
                    rooms.add(mapLocalRow(cols));
                }
                return rooms;
            }
            throw e;
        }
    }

    @Override
    public List<Rooms> findAvailableRoomsForDates(LocalDate checkIn, LocalDate checkOut) throws SQLException {
        List<Rooms> rooms = new ArrayList<>();
        String sql = "SELECT r.ma_phong, r.ky_hieu_phong, r.loai_phong, r.gia_moi_ngay, r.trang_thai "
                + "FROM dbo.PhongLuuTru r "
                + "WHERE r.trang_thai <> 'MAINTENANCE' "
                + "  AND NOT EXISTS ("
                + "      SELECT 1 FROM dbo.BoardingDetails b "
                + "      JOIN dbo.LichHen a ON a.ma_lich_hen = b.ma_lich_hen "
                + "      WHERE b.ma_phong = r.ma_phong "
                + "        AND a.trang_thai IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS') "
                + "        AND b.ngay_nhan_phong < ? AND b.ngay_tra_phong > ?"
                + "  ) "
                + "ORDER BY r.gia_moi_ngay, r.ky_hieu_phong";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {
            stmt.setDate(1, Date.valueOf(checkOut));
            stmt.setDate(2, Date.valueOf(checkIn));
            try (ResultSet rs = stmt.executeQuery()) {
                while (rs.next()) {
                    rooms.add(mapRow(rs));
                }
            }
            return rooms;
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                String localSql = "SELECT r.ma_phong, r.ky_hieu_phong, r.loai_phong, r.gia_moi_ngay, r.trang_thai "
                        + "FROM dbo.PhongLuuTru r "
                        + "WHERE r.trang_thai <> 'MAINTENANCE' "
                        + "  AND NOT EXISTS ("
                        + "      SELECT 1 FROM dbo.BoardingDetails b "
                        + "      JOIN dbo.LichHen a ON a.ma_lich_hen = b.ma_lich_hen "
                        + "      WHERE b.ma_phong = r.ma_phong "
                        + "        AND a.trang_thai IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS') "
                        + "        AND b.ngay_nhan_phong < CONVERT(DATE, @p0) AND b.ngay_tra_phong > CONVERT(DATE, @p1)"
                        + "  ) "
                        + "ORDER BY r.gia_moi_ngay, r.ky_hieu_phong";
                for (String[] cols : DBUtil.queryLocalSql(localSql,
                        DBUtil.localLocalDateParam(checkOut), DBUtil.localLocalDateParam(checkIn))) {
                    rooms.add(mapLocalRow(cols));
                }
                return rooms;
            }
            throw e;
        }
    }

    @Override
    public Rooms findById(int roomId) throws SQLException {
        String sql = "SELECT ma_phong, ky_hieu_phong, loai_phong, gia_moi_ngay, trang_thai FROM dbo.PhongLuuTru WHERE ma_phong = ?";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {
            stmt.setInt(1, roomId);
            try (ResultSet rs = stmt.executeQuery()) {
                return rs.next() ? mapRow(rs) : null;
            }
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                String localSql = "SELECT ma_phong, ky_hieu_phong, loai_phong, gia_moi_ngay, trang_thai FROM dbo.PhongLuuTru WHERE ma_phong = @p0";
                List<String[]> rows = DBUtil.queryLocalSql(localSql, DBUtil.localIntParam(roomId));
                return rows.isEmpty() ? null : mapLocalRow(rows.get(0));
            }
            throw e;
        }
    }
}
