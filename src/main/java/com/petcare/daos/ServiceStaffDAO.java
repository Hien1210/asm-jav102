package com.petcare.daos;

import com.petcare.utils.DBUtil;
import java.sql.*;
import java.time.LocalDate;
import java.util.*;

public class ServiceStaffDAO {
    public List<String> busy(java.time.LocalDateTime start, java.time.LocalDateTime end) throws SQLException {
        String sql = """
            SELECT DISTINCT x.ma_nhan_vien
            FROM dbo.ChiTietLichHen x JOIN dbo.LichHen a ON a.ma_lich_hen=x.ma_lich_hen
            WHERE a.trang_thai IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS')
              AND x.trang_thai_chi_tiet NOT IN ('CANCELLED','COMPLETED')
              AND x.bat_dau_du_kien < ? AND x.ket_thuc_du_kien > ?
            """;
        List<String> ids = new ArrayList<>();
        try (Connection c=DBUtil.getConnection(); PreparedStatement s=c.prepareStatement(sql)) {
            s.setTimestamp(1,Timestamp.valueOf(end));
            s.setTimestamp(2,Timestamp.valueOf(start));
            try (ResultSet r=s.executeQuery()) {
                while (r.next()) ids.add(r.getString(1));
            }
        }
        return ids;
    }
    public List<Map<String,Object>> list(int staffId) throws SQLException {
        String sql = """
            SELECT d.ma_dich_vu, d.ten, u.ma_tai_khoan, u.ho_ten, k.ma_nhan_vien,
                   (SELECT TOP 1 CONCAT(CONVERT(char(10),c.ngay_lam_viec,103),' · ',
                                CONVERT(char(5),c.gio_bat_dau,108),' - ',CONVERT(char(5),c.gio_ket_thuc,108))
                    FROM dbo.CaLamViec c
                    WHERE c.ma_nhan_vien=u.ma_tai_khoan AND
                        (c.ngay_lam_viec>CAST(DATEADD(hour,7,SYSUTCDATETIME()) AS date)
                         OR (c.ngay_lam_viec=CAST(DATEADD(hour,7,SYSUTCDATETIME()) AS date)
                             AND c.gio_ket_thuc>CAST(DATEADD(hour,7,SYSUTCDATETIME()) AS time)))
                    ORDER BY c.ngay_lam_viec,c.gio_bat_dau),
                   COUNT(k.ma_nhan_vien) OVER(PARTITION BY d.ma_dich_vu)
            FROM dbo.DichVu d CROSS JOIN dbo.TaiKhoan u
            LEFT JOIN dbo.KyNangNhanVien k ON k.ma_dich_vu=d.ma_dich_vu AND k.ma_nhan_vien=u.ma_tai_khoan
            WHERE d.dang_hoat_dong=1 AND d.nhom_dich_vu<>'BOARDING'
              AND u.vai_tro='STAFF' AND u.dang_hoat_dong=1 AND (?=0 OR u.ma_tai_khoan=?)
            ORDER BY d.ma_dich_vu DESC,u.ho_ten
            """;
        var rows = new ArrayList<Map<String,Object>>();
        try (Connection c=DBUtil.getConnection(); PreparedStatement s=c.prepareStatement(sql)) {
            s.setInt(1,staffId);
            s.setInt(2,staffId);
            try (ResultSet r=s.executeQuery()) {
                while (r.next()) {
                    String shift=r.getString(6);
                    rows.add(Map.of("serviceId",r.getInt(1),"service",r.getString(2),
                            "staffId",r.getInt(3),"staff",r.getString(4),"assigned",r.getObject(5)!=null,
                            "shift",shift==null ? "Chưa có ca" : shift,"count",r.getInt(7)));
                }
            }
        }
        return rows;
    }

    public void assign(int actor,int staff,int service,boolean assign) throws SQLException {
        try (Connection c=DBUtil.getConnection(); CallableStatement s=c.prepareCall("{call dbo.SetServiceStaff(?,?,?,?)}")) {
            s.setInt(1,actor);
            s.setInt(2,staff);
            s.setInt(3,service);
            s.setBoolean(4,assign);
            s.execute();
        }
    }

    public List<String> slots(int staff,int service,int pet,int owner,LocalDate day) throws SQLException {
        List<String> times=new ArrayList<>();
        try (Connection c=DBUtil.getConnection(); CallableStatement s=c.prepareCall("{call dbo.ListServiceSlots(?,?,?,?,?)}")) {
            s.setInt(1,staff);
            s.setInt(2,service);
            s.setInt(3,pet);
            s.setInt(4,owner);
            s.setDate(5,java.sql.Date.valueOf(day));
            try (ResultSet r=s.executeQuery()) {
                while(r.next()) times.add(r.getTimestamp(1).toLocalDateTime()+"–"+r.getTime(2).toLocalTime());
            }
        }
        return times;
    }
}
