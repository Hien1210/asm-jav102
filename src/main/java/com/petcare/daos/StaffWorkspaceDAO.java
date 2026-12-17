package com.petcare.daos;

import com.petcare.utils.DBUtil;
import java.sql.*;
import java.time.LocalDate;
import java.util.*;

/** Read-only supporting data. Payment mutations remain in PaymentDAOImpl/ConfirmCounterCash. */
public class StaffWorkspaceDAO {
    public List<Map<String,Object>> skills(int staffId) throws SQLException {
        return query("SELECT s.ma_dich_vu AS service_id,s.ten AS name,s.nhom_dich_vu AS category FROM dbo.KyNangNhanVien k JOIN dbo.DichVu s ON s.ma_dich_vu=k.ma_dich_vu WHERE k.ma_nhan_vien=? ORDER BY s.ten",staffId);
    }
    public List<Map<String,Object>> pendingCash(Integer appointmentId) throws SQLException {
        String sql="SELECT p.ma_thanh_toan AS payment_id,p.ma_lich_hen AS appointment_id,p.so_tien AS amount,u.ho_ten customer_name,t.ten pet_name,a.tong_tien AS total_amount FROM dbo.ThanhToan p JOIN dbo.LichHen a ON a.ma_lich_hen=p.ma_lich_hen JOIN dbo.TaiKhoan u ON u.ma_tai_khoan=a.ma_khach_hang JOIN dbo.ThuCung t ON t.ma_thu_cung=a.ma_thu_cung WHERE p.phuong_thuc='CASH' AND p.loai_thanh_toan='CHARGE' AND p.trang_thai='PENDING' AND a.trang_thai NOT IN ('DRAFT','CANCELLED','NO_SHOW')";
        return appointmentId==null?query(sql+" ORDER BY p.ma_thanh_toan DESC"):query(sql+" AND p.ma_lich_hen=? ORDER BY p.ma_thanh_toan DESC",appointmentId);
    }

    public List<Map<String,Object>> charges(Integer appointmentId, LocalDate day, String method) throws SQLException {
        return charges(appointmentId,day,method,"","");
    }

    public List<Map<String,Object>> charges(Integer appointmentId, LocalDate day, String method,
                                             String term,String state) throws SQLException {
        String sql = """
            SELECT p.ma_thanh_toan payment_id,p.ma_lich_hen appointment_id,p.so_tien amount,
                   u.ho_ten customer_name,t.ten pet_name,p.trang_thai payment_status,p.thanh_toan_luc paid_at,
                   COALESCE(b.ngay_nhan_phong,CAST(s.starts AS date)) visit_day
            FROM dbo.ThanhToan p JOIN dbo.LichHen a ON a.ma_lich_hen=p.ma_lich_hen
            JOIN dbo.TaiKhoan u ON u.ma_tai_khoan=a.ma_khach_hang JOIN dbo.ThuCung t ON t.ma_thu_cung=a.ma_thu_cung
            LEFT JOIN dbo.BoardingDetails b ON b.ma_lich_hen=a.ma_lich_hen
            OUTER APPLY (SELECT MIN(bat_dau_du_kien) starts FROM dbo.ChiTietLichHen WHERE ma_lich_hen=a.ma_lich_hen) s
            WHERE p.phuong_thuc=? AND p.loai_thanh_toan='CHARGE'
              AND ((p.trang_thai='PENDING' AND a.trang_thai NOT IN ('DRAFT','CANCELLED','NO_SHOW'))
                   OR (p.phuong_thuc='ONLINE' AND p.trang_thai IN ('PAID','FAILED')))
              AND (?='' OR p.trang_thai=?) AND (CHARINDEX(?,u.ho_ten)>0 OR CHARINDEX(?,u.so_dien_thoai)>0)
            """;
        String order=" ORDER BY p.ma_thanh_toan DESC";
        if (appointmentId!=null) return query(sql+" AND p.ma_lich_hen=?"+order,method,state,state,term,term,appointmentId);
        return query(sql+"""
             AND CASE WHEN p.trang_thai='PAID' THEN CAST(p.thanh_toan_luc AS date)
                 ELSE COALESCE(b.ngay_nhan_phong,CAST(s.starts AS date)) END=?
            """+order,method,state,state,term,term,day);
    }

    public Map<String,Object> invoiceOwner(int appointment) throws SQLException {
        var rows=query("""
            SELECT u.ma_tai_khoan customer_id,u.ho_ten customer_name
            FROM dbo.LichHen a JOIN dbo.TaiKhoan u ON u.ma_tai_khoan=a.ma_khach_hang
            WHERE a.ma_lich_hen=? AND a.trang_thai<>'DRAFT'
            """,appointment);
        return rows.isEmpty() ? null : rows.get(0);
    }

    public int onlineOwner(int payment, int appointment) throws SQLException {
        var rows=query("""
            SELECT a.ma_khach_hang owner_id FROM dbo.LichHen a JOIN dbo.ThanhToan p ON p.ma_lich_hen=a.ma_lich_hen
            WHERE p.ma_thanh_toan=? AND a.ma_lich_hen=? AND p.phuong_thuc='ONLINE' AND p.loai_thanh_toan='CHARGE'
            """,payment,appointment);
        if (rows.isEmpty()) throw new IllegalArgumentException();
        return (int)rows.get(0).get("owner_id");
    }

    public List<Map<String,Object>> boarding(LocalDate day) throws SQLException {
        return query("""
            SELECT r.ky_hieu_phong room_code,r.loai_phong room_type,r.trang_thai room_state,
                   b.ma_lich_hen appointment_id,b.ngay_nhan_phong arrival,b.ngay_tra_phong departure,
                   a.trang_thai booking_state,t.ten pet_name,u.ho_ten customer_name
            FROM dbo.PhongLuuTru r LEFT JOIN (dbo.BoardingDetails b
              JOIN dbo.LichHen a ON a.ma_lich_hen=b.ma_lich_hen AND a.trang_thai IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS','COMPLETED')
              JOIN dbo.ThuCung t ON t.ma_thu_cung=a.ma_thu_cung JOIN dbo.TaiKhoan u ON u.ma_tai_khoan=a.ma_khach_hang)
              ON b.ma_phong=r.ma_phong AND b.ngay_nhan_phong<=? AND (b.ngay_tra_phong>=? OR a.trang_thai IN ('CHECKED_IN','IN_PROGRESS'))
            ORDER BY r.ky_hieu_phong,b.ngay_nhan_phong
            """,day,day);
    }

    public List<Map<String,Object>> cashHistory(LocalDate day) throws SQLException {
        return query("SELECT p.ma_thanh_toan AS payment_id,p.ma_lich_hen AS appointment_id,p.so_tien AS amount,p.thanh_toan_luc AS paid_at,u.ho_ten customer_name,t.ten pet_name FROM dbo.ThanhToan p JOIN dbo.LichHen a ON a.ma_lich_hen=p.ma_lich_hen JOIN dbo.TaiKhoan u ON u.ma_tai_khoan=a.ma_khach_hang JOIN dbo.ThuCung t ON t.ma_thu_cung=a.ma_thu_cung WHERE p.phuong_thuc='CASH' AND p.loai_thanh_toan='CHARGE' AND p.trang_thai='PAID' AND p.thanh_toan_luc>=? AND p.thanh_toan_luc<? ORDER BY p.thanh_toan_luc DESC,p.ma_thanh_toan DESC",day,day.plusDays(1));
    }
    private List<Map<String,Object>> query(String sql,Object... args) throws SQLException {
        try(Connection c=DBUtil.getConnection();PreparedStatement s=c.prepareStatement(sql)) {
            for(int i=0;i<args.length;i++) { Object value=args[i]; if(value instanceof LocalDate date)s.setDate(i+1,java.sql.Date.valueOf(date));else s.setObject(i+1,value); }
            try(ResultSet rs=s.executeQuery()) { List<Map<String,Object>> rows=new ArrayList<>();ResultSetMetaData meta=rs.getMetaData();while(rs.next()){Map<String,Object> row=new LinkedHashMap<>();for(int i=1;i<=meta.getColumnCount();i++)row.put(meta.getColumnLabel(i),rs.getObject(i));rows.add(row);}return rows; }
        }
    }
}
