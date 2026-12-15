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
