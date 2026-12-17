package com.petcare.daos;

import com.petcare.utils.PublicIds;

import com.petcare.models.AdminReport;
import com.petcare.models.ReportInvoice;
import com.petcare.models.ReportInvoice.Item;
import com.petcare.services.AdminOperationsPolicy;
import com.petcare.services.AdminOperationsPolicy.Range;
import com.petcare.utils.DBUtil;
import java.math.BigDecimal;
import java.sql.*;
import java.time.LocalDate;
import java.util.*;

public class AdminOperationsDAO {
    private static final int PAGE_SIZE=25;
    private static final String APPOINTMENTS_FROM=" FROM dbo.LichHen a JOIN dbo.TaiKhoan u ON u.ma_tai_khoan=a.ma_khach_hang JOIN dbo.ThuCung p ON p.ma_thu_cung=a.ma_thu_cung "
            +"OUTER APPLY (SELECT MIN(bat_dau_du_kien) starts,MAX(ket_thuc_du_kien) ends FROM dbo.ChiTietLichHen WHERE ma_lich_hen=a.ma_lich_hen) s "
            +"LEFT JOIN dbo.BoardingDetails b ON b.ma_lich_hen=a.ma_lich_hen "
            +"CROSS APPLY (SELECT COALESCE(s.starts,CAST(b.ngay_nhan_phong AS DATETIME2),a.ngay_tao) starts,COALESCE(s.ends,CAST(b.ngay_tra_phong AS DATETIME2),a.ngay_tao) ends) d ";
    private static final String APPOINTMENTS_SELECT="SELECT a.ma_lich_hen,a.ma_khach_hang,a.ma_thu_cung,a.loai_lich_hen,a.trang_thai,a.ly_do_huy,a.tong_tien,a.ngay_tao,"
            +"u.ho_ten customer_name,u.so_dien_thoai,u.thu_dien_tu,p.ten pet_name,p.loai_thu_cung,d.starts,d.ends"+APPOINTMENTS_FROM;
    public Page appointments(Range range,String status,String type,String search,int requestedPage) throws SQLException {
        String where=" WHERE d.starts>=? AND d.starts<? AND (?='ALL' OR a.trang_thai=?) AND (?='ALL' OR a.loai_lich_hen=?) "
                +"AND (?='' OR u.ho_ten LIKE ? ESCAPE '!' OR u.so_dien_thoai LIKE ? ESCAPE '!' OR p.ten LIKE ? ESCAPE '!' OR a.ma_lich_hen=?)";
        String like="%"+search.replace("!","!!").replace("%","!%").replace("_","!_").replace("[","![")+"%";
        List<Object> args=new ArrayList<>(List.of(range.getStart(),range.getUntil(),status,status,type,type,search,like,like,like,java.util.Objects.requireNonNullElse(PublicIds.lookup("appointment",search.replaceFirst("^#","")), "-1")));
        try(Connection c=DBUtil.getConnection()) {
            long total=((Number)query(c,"SELECT COUNT_BIG(*) total"+APPOINTMENTS_FROM+where,args.toArray()).get(0).get("total")).longValue();
            int pages=(int)Math.max(1,Math.min(Integer.MAX_VALUE,(total+PAGE_SIZE-1)/PAGE_SIZE));
            int page=Math.min(requestedPage,pages);
            args.add((long)(page-1)*PAGE_SIZE); args.add(PAGE_SIZE);
            var rows=query(c,APPOINTMENTS_SELECT+where+" ORDER BY d.starts DESC,a.ma_lich_hen DESC OFFSET ? ROWS FETCH NEXT ? ROWS ONLY",args.toArray());
            return new Page(rows,total,page,pages);
        }
    }
    public Map<String,Object> detail(int id) throws SQLException {
        try(Connection c=DBUtil.getConnection()) {
            var rows=query(c,APPOINTMENTS_SELECT+" WHERE a.ma_lich_hen=?",id);
            if(rows.isEmpty()) return null;
            var detail=rows.get(0);
            detail.put("services",query(c,"SELECT s.ma_dich_vu,v.ten service_name,u.ho_ten staff_name,s.bat_dau_du_kien,s.ket_thuc_du_kien,s.trang_thai_chi_tiet,s.gia_khi_dat FROM dbo.ChiTietLichHen s JOIN dbo.DichVu v ON v.ma_dich_vu=s.ma_dich_vu JOIN dbo.TaiKhoan u ON u.ma_tai_khoan=s.ma_nhan_vien WHERE s.ma_lich_hen=? ORDER BY s.bat_dau_du_kien",id));
            var boarding=query(c,"SELECT b.*,r.ky_hieu_phong,r.loai_phong FROM dbo.BoardingDetails b JOIN dbo.PhongLuuTru r ON r.ma_phong=b.ma_phong WHERE b.ma_lich_hen=?",id);
            detail.put("boarding",boarding.isEmpty()?Map.of():boarding.get(0));
            detail.put("payments",query(c,"SELECT ma_thanh_toan,so_tien,phuong_thuc,trang_thai,loai_thanh_toan,thanh_toan_luc,ma_tham_chieu_giao_dich FROM dbo.ThanhToan WHERE ma_lich_hen=? ORDER BY ma_thanh_toan DESC",id));
            return detail;
        }
    }
    public int changeStatus(int actorId,int id,String expected,String status,String reason) throws SQLException {
        try(Connection c=DBUtil.getConnection()) {
            c.setAutoCommit(false);
            try {
                var actor=query(c,"SELECT vai_tro,dang_hoat_dong FROM dbo.TaiKhoan WITH (UPDLOCK,HOLDLOCK) WHERE ma_tai_khoan=?",actorId);
                if(actor.isEmpty()||!"ADMIN".equalsIgnoreCase((String)actor.get(0).get("vai_tro"))||!Boolean.TRUE.equals(actor.get(0).get("dang_hoat_dong")))
                    throw new IllegalArgumentException("Bạn không còn quyền quản trị đang hoạt động.");
                var rows=query(c,"SELECT trang_thai,ma_khach_hang FROM dbo.LichHen WITH (UPDLOCK,HOLDLOCK) WHERE ma_lich_hen=?",id);
                if(rows.isEmpty()) throw new IllegalArgumentException("Lịch hẹn không tồn tại.");
                String current=(String)rows.get(0).get("trang_thai");
                if(!current.equals(expected)) throw new IllegalArgumentException("Trạng thái lịch đã thay đổi. Tải lại trang trước khi cập nhật.");
                AdminOperationsPolicy.checkTransition(current,status,reason);
                try(CallableStatement cs=c.prepareCall("{call dbo.SetAppointmentStatus(?,?,?)}")) {
                    cs.setInt(1,id); cs.setString(2,status); cs.setString(3,"CANCELLED".equals(status)?reason.trim():null); cs.execute();
                }
                c.commit(); return ((Number)rows.get(0).get("ma_khach_hang")).intValue();
            } catch(SQLException|RuntimeException e) { c.rollback(); throw e; }
        }
    }
    public List<ReportInvoice> invoices(Range range) throws SQLException {
        String sql = """
                SELECT a.ma_lich_hen, a.ngay_tao, a.trang_thai, a.tong_tien, a.tien_dieu_chinh,
                       u.ho_ten, p.ten pet, a.gia_goi_khi_dat, co.ten combo_name,
                       s.ten service_name, l.gia_khi_dat, l.trang_thai_chi_tiet, staff.ho_ten staff_name,
                       r.ky_hieu_phong, r.loai_phong, b.gia_moi_ngay_khi_dat,
                       DATEDIFF(day,b.ngay_nhan_phong,b.ngay_tra_phong) nights,
                       ISNULL(pay.paid,0) paid, ISNULL(pay.pending,0) pending, ISNULL(pay.refunded,0) refunded
                FROM dbo.LichHen a
                JOIN dbo.TaiKhoan u ON u.ma_tai_khoan=a.ma_khach_hang
                JOIN dbo.ThuCung p ON p.ma_thu_cung=a.ma_thu_cung
                LEFT JOIN dbo.GoiDichVu co ON co.ma_goi_dich_vu=a.ma_goi_dich_vu
                LEFT JOIN dbo.ChiTietLichHen l ON l.ma_lich_hen=a.ma_lich_hen
                LEFT JOIN dbo.DichVu s ON s.ma_dich_vu=l.ma_dich_vu
                LEFT JOIN dbo.TaiKhoan staff ON staff.ma_tai_khoan=l.ma_nhan_vien
                LEFT JOIN dbo.BoardingDetails b ON b.ma_lich_hen=a.ma_lich_hen
                LEFT JOIN dbo.PhongLuuTru r ON r.ma_phong=b.ma_phong
                OUTER APPLY (
                    SELECT SUM(CASE WHEN loai_thanh_toan='CHARGE' AND trang_thai='PAID' THEN so_tien END) paid,
                           SUM(CASE WHEN loai_thanh_toan='CHARGE' AND trang_thai='PENDING' THEN so_tien END) pending,
                           SUM(CASE WHEN loai_thanh_toan='REFUND' AND trang_thai='PAID' THEN so_tien END) refunded
                    FROM dbo.ThanhToan WHERE ma_lich_hen=a.ma_lich_hen
                ) pay
                WHERE a.ngay_tao>=? AND a.ngay_tao<? AND a.trang_thai<>'DRAFT'
                ORDER BY a.ngay_tao, a.ma_lich_hen, l.bat_dau_du_kien, l.ma_dich_vu
                """;
        List<ReportInvoice> invoices = new ArrayList<>();
        try (Connection c = DBUtil.getConnection(); PreparedStatement ps = c.prepareStatement(sql)) {
            ps.setTimestamp(1, range.getStart());
            ps.setTimestamp(2, range.getUntil());
            try (ResultSet rs = ps.executeQuery()) {
                ReportInvoice invoice = null;
                while (rs.next()) {
                    int id = rs.getInt("ma_lich_hen");
                    BigDecimal combo = rs.getBigDecimal("gia_goi_khi_dat");
                    if (invoice == null || invoice.id() != id) {
                        invoice = new ReportInvoice(id, rs.getDate("ngay_tao").toLocalDate(),
                                rs.getString("ho_ten"), rs.getString("pet"), rs.getString("trang_thai"),
                                rs.getBigDecimal("tong_tien"), rs.getBigDecimal("paid"),
                                rs.getBigDecimal("pending"), rs.getBigDecimal("refunded"), new ArrayList<>());
                        invoices.add(invoice);
                        if (combo != null)
                            invoice.items().add(new Item("Combo: " + rs.getString("combo_name"), "", 1, combo, "Giá gói"));
                        if (rs.getString("ky_hieu_phong") != null)
                            invoice.items().add(new Item("Phòng " + rs.getString("ky_hieu_phong") + " • " + rs.getString("loai_phong"),
                                    "", rs.getLong("nights"), rs.getBigDecimal("gia_moi_ngay_khi_dat"), "Đêm"));
                        BigDecimal adjustment = rs.getBigDecimal("tien_dieu_chinh");
                        if (adjustment.signum() != 0)
                            invoice.items().add(new Item("Điều chỉnh", "", 1, adjustment, ""));
                    }
                    if (rs.getString("service_name") != null) {
                        String note = combo == null ? "" : "Trong combo";
                        if ("CANCELLED".equals(rs.getString("trang_thai_chi_tiet"))) note = ("Đã hủy " + note).trim();
                        invoice.items().add(new Item(rs.getString("service_name"), rs.getString("staff_name"),
                                1, combo == null ? rs.getBigDecimal("gia_khi_dat") : null, note));
                    }
                }
            }
        }
        return invoices;
    }

    public AdminReport report(Range range) throws SQLException {
        try(Connection c=DBUtil.getConnection()) {
            Object[] bounds={range.getStart(),range.getUntil()};
            var bookings=query(c,"SELECT CONVERT(date,ngay_tao) day,trang_thai,COUNT_BIG(*) total FROM dbo.LichHen WHERE ngay_tao>=? AND ngay_tao<? GROUP BY CONVERT(date,ngay_tao),trang_thai",bounds);
            var payments=query(c,"SELECT CONVERT(date,thanh_toan_luc) day,SUM(CASE WHEN loai_thanh_toan='CHARGE' THEN so_tien ELSE 0 END) charges,SUM(CASE WHEN loai_thanh_toan='REFUND' THEN so_tien ELSE 0 END) refunds FROM dbo.ThanhToan WHERE trang_thai='PAID' AND thanh_toan_luc>=? AND thanh_toan_luc<? GROUP BY CONVERT(date,thanh_toan_luc)",bounds);
            Object[] serviceBounds={bounds[0],bounds[1],bounds[0],bounds[1],bounds[0],bounds[1]};
            var services=query(c,"SELECT TOP(10) name,uses FROM (" +
                    "SELECT s.ten AS name,COUNT_BIG(*) uses FROM dbo.ChiTietLichHen l JOIN dbo.DichVu s ON s.ma_dich_vu=l.ma_dich_vu JOIN dbo.LichHen a ON a.ma_lich_hen=l.ma_lich_hen WHERE a.ngay_tao>=? AND a.ngay_tao<? AND a.trang_thai NOT IN ('DRAFT','CANCELLED','NO_SHOW') AND l.trang_thai_chi_tiet<>'CANCELLED' GROUP BY s.ma_dich_vu,s.ten " +
                    "UNION ALL " +
                    "SELECT N'Lưu trú (phòng)' AS name,COUNT_BIG(*) uses FROM dbo.LichHen a WHERE a.ngay_tao>=? AND a.ngay_tao<? AND a.loai_lich_hen='BOARDING' AND a.trang_thai NOT IN ('DRAFT','CANCELLED','NO_SHOW') HAVING COUNT_BIG(*)>0 " +
                    "UNION ALL " +
                    "SELECT N'Combo: '+co.ten AS name,COUNT_BIG(*) uses FROM dbo.LichHen a JOIN dbo.GoiDichVu co ON co.ma_goi_dich_vu=a.ma_goi_dich_vu WHERE a.ngay_tao>=? AND a.ngay_tao<? AND a.trang_thai NOT IN ('DRAFT','CANCELLED','NO_SHOW') GROUP BY co.ma_goi_dich_vu,co.ten" +
                    ") combined ORDER BY uses DESC,name",serviceBounds);
            var counts=query(c,"SELECT (SELECT COUNT_BIG(*) FROM dbo.TaiKhoan WHERE vai_tro='CUSTOMER' AND ngay_tao>=? AND ngay_tao<?) customers,(SELECT COUNT_BIG(*) FROM dbo.ThuCung WHERE ngay_tao>=? AND ngay_tao<?) pets",range.getStart(),range.getUntil(),range.getStart(),range.getUntil()).get(0);
            Map<String,Long> statuses=new LinkedHashMap<>();
            Map<LocalDate,Long> dailyBookings=new HashMap<>();
            for(var row:bookings) {
                long count=((Number)row.get("total")).longValue();
                statuses.merge((String)row.get("trang_thai"),count,Long::sum);
                dailyBookings.merge(((java.sql.Date)row.get("day")).toLocalDate(),count,Long::sum);
            }
            Map<LocalDate,Map<String,Object>> dailyPayments=new HashMap<>();
            for(var row:payments) dailyPayments.put(((java.sql.Date)row.get("day")).toLocalDate(),row);
            List<AdminReport.Day> days=new ArrayList<>();
            for(LocalDate day=range.getFrom();!day.isAfter(range.getTo());day=day.plusDays(1)) {
                var payment=dailyPayments.get(day);
                days.add(new AdminReport.Day(day,payment==null?BigDecimal.ZERO:(BigDecimal)payment.get("charges"),payment==null?BigDecimal.ZERO:(BigDecimal)payment.get("refunds"),dailyBookings.getOrDefault(day,0L)));
            }
            return new AdminReport(days,statuses,services,((Number)counts.get("customers")).longValue(),((Number)counts.get("pets")).longValue());
        }
    }
    private static List<Map<String,Object>> query(Connection c,String sql,Object...args) throws SQLException {
        try(PreparedStatement ps=c.prepareStatement(sql)) {
            ps.setQueryTimeout(20);
            for(int i=0;i<args.length;i++) ps.setObject(i+1,args[i]);
            try(ResultSet rs=ps.executeQuery()) {
                List<Map<String,Object>> rows=new ArrayList<>();
                while(rs.next()) {
                    Map<String,Object> row=new LinkedHashMap<>();
                    for(int i=1;i<=rs.getMetaData().getColumnCount();i++) row.put(rs.getMetaData().getColumnLabel(i),rs.getObject(i));
                    rows.add(row);
                }
                return rows;
            }
        }
    }
    public static final class Page {
        private final List<Map<String,Object>> rows;
        private final long total;
        private final int page,pages;
        public Page(List<Map<String,Object>> rows,long total,int page,int pages) { this.rows=rows; this.total=total; this.page=page; this.pages=pages; }
        public List<Map<String,Object>> getRows() { return rows; }
        public long getTotal() { return total; }
        public int getPage() { return page; }
        public int getPages() { return pages; }
    }
}
