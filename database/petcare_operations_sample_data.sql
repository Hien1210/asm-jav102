  -- Dữ liệu demo cho Báo cáo vận hành. Chạy sau petcare_sample_data.sql trên database demo.
  -- Bao phủ ba năm dương lịch trước và năm hiện tại đến hôm qua, theo giờ Việt Nam.
  USE [PetCare];
  SET NOCOUNT ON;
  SET XACT_ABORT ON;
  SET ANSI_NULLS ON;
  SET QUOTED_IDENTIFIER ON;
  SET ANSI_PADDING ON;
  SET ANSI_WARNINGS ON;
  SET ARITHABORT ON;
  SET CONCAT_NULL_YIELDS_NULL ON;
  SET NUMERIC_ROUNDABORT OFF;

  BEGIN TRY
      DROP TABLE IF EXISTS #ops_active, #ops_charges, #ops_created, #ops_batch, #ops_days;
      BEGIN TRANSACTION;
      EXEC dbo.AcquirePetCareLock;

      DECLARE @today DATE = CONVERT(DATE, SYSUTCDATETIME() AT TIME ZONE 'UTC' AT TIME ZONE 'SE Asia Standard Time');
      DECLARE @first_day DATE = DATEFROMPARTS(YEAR(@today) - 3, 1, 1);
      DECLARE @hash NVARCHAR(255) = N'$2a$10$td49U4CWtR96ZKZiGXyg0.3Lty4ueztfMluYEZKhFX25fDqavOpZy';

      DECLARE @profiles TABLE (slot INT PRIMARY KEY, ho_ten NVARCHAR(100), ten_thu_cung NVARCHAR(100));
      INSERT @profiles VALUES (1,N'Khách báo cáo An',N'Mochi'), (2,N'Khách báo cáo Bình',N'Bông'),
          (3,N'Khách báo cáo Chi',N'Mây'), (4,N'Khách báo cáo Dung',N'Cốm'),
          (5,N'Khách báo cáo Giang',N'Đậu'), (6,N'Khách báo cáo Hà',N'Sữa');

      INSERT dbo.TaiKhoan(ho_ten, thu_dien_tu, mat_khau_bam, vai_tro, ngay_tao)
      SELECT p.ho_ten, CONCAT(N'baocao.demo',p.slot,N'@petcare.example'), @hash, 'CUSTOMER', @first_day
      FROM @profiles p
      WHERE NOT EXISTS (SELECT 1 FROM dbo.TaiKhoan u
          WHERE u.thu_dien_tu = CONCAT(N'baocao.demo',p.slot,N'@petcare.example'));

      IF NOT EXISTS (SELECT 1 FROM dbo.TaiKhoan WHERE thu_dien_tu=N'nhanvien.baocao@petcare.example')
          INSERT dbo.TaiKhoan(ho_ten,thu_dien_tu,mat_khau_bam,vai_tro,ngay_tao)
          VALUES(N'Nhân viên báo cáo demo',N'nhanvien.baocao@petcare.example',@hash,'STAFF',@first_day);
      DECLARE @staff INT = (SELECT ma_tai_khoan FROM dbo.TaiKhoan
          WHERE thu_dien_tu=N'nhanvien.baocao@petcare.example' AND vai_tro='STAFF' AND dang_hoat_dong=1);

      INSERT dbo.ThuCung(ma_chu_so_huu,ten,loai_thu_cung,giong,can_nang_kg,ngay_sinh)
      SELECT u.ma_tai_khoan,p.ten_thu_cung,CASE WHEN p.slot%2=0 THEN N'Chó' ELSE N'Mèo' END,
          CASE WHEN p.slot%2=0 THEN N'Poodle' ELSE N'Mèo Anh' END,4+p.slot/2.0,DATEADD(YEAR,-1,@first_day)
      FROM @profiles p JOIN dbo.TaiKhoan u ON u.thu_dien_tu=CONCAT(N'baocao.demo',p.slot,N'@petcare.example')
      WHERE u.vai_tro='CUSTOMER' AND u.dang_hoat_dong=1 AND NOT EXISTS (
          SELECT 1 FROM dbo.ThuCung t WHERE t.ma_chu_so_huu=u.ma_tai_khoan AND t.ten=p.ten_thu_cung);

      DECLARE @pets TABLE(slot INT PRIMARY KEY, customer_id INT, pet_id INT);
      INSERT @pets
      SELECT p.slot,u.ma_tai_khoan,MIN(t.ma_thu_cung)
      FROM @profiles p JOIN dbo.TaiKhoan u ON u.thu_dien_tu=CONCAT(N'baocao.demo',p.slot,N'@petcare.example')
      JOIN dbo.ThuCung t ON t.ma_chu_so_huu=u.ma_tai_khoan AND t.ten=p.ten_thu_cung
      WHERE u.vai_tro='CUSTOMER' AND u.dang_hoat_dong=1
      GROUP BY p.slot,u.ma_tai_khoan;

      DECLARE @services TABLE(slot INT PRIMARY KEY, service_id INT, duration_minutes INT, price DECIMAL(12,2));
      INSERT @services
      SELECT ROW_NUMBER() OVER(ORDER BY s.ma_dich_vu),s.ma_dich_vu,s.thoi_luong_phut,s.gia
      FROM dbo.DichVu s WHERE s.dang_hoat_dong=1 AND s.nhom_dich_vu<>'BOARDING'
          AND s.thoi_luong_phut BETWEEN 1 AND 120 AND s.gia>0;
      DECLARE @service_count INT = @@ROWCOUNT;
      IF @staff IS NULL OR (SELECT COUNT(*) FROM @pets)<>6 OR @service_count=0
          OR NOT EXISTS(SELECT 1 FROM dbo.GioMoCua WHERE da_dong_cua=0 AND DATEDIFF(MINUTE,gio_mo_cua,gio_dong_cua)>=120)
          THROW 51220, N'Cần tài khoản demo hoạt động, giờ mở cửa và ít nhất một dịch vụ có giá dương.', 1;

      INSERT dbo.KyNangNhanVien(ma_nhan_vien,ma_dich_vu)
      SELECT @staff,s.service_id FROM @services s
      WHERE NOT EXISTS(SELECT 1 FROM dbo.KyNangNhanVien k WHERE k.ma_nhan_vien=@staff AND k.ma_dich_vu=s.service_id);

      IF NOT EXISTS(SELECT 1 FROM dbo.PhongLuuTru WHERE ky_hieu_phong=N'BC-DEMO')
          INSERT dbo.PhongLuuTru(ky_hieu_phong,loai_phong,gia_moi_ngay,trang_thai)
          VALUES(N'BC-DEMO',N'Phòng báo cáo demo',250000,'AVAILABLE');
      DECLARE @room INT, @rate DECIMAL(12,2);
      SELECT @room=ma_phong,@rate=gia_moi_ngay FROM dbo.PhongLuuTru
      WHERE ky_hieu_phong=N'BC-DEMO' AND trang_thai<>'MAINTENANCE' AND gia_moi_ngay>0;
      IF @room IS NULL THROW 51221, N'Phòng BC-DEMO cần có giá dương và đang mở sử dụng.', 1;

      CREATE TABLE #ops_days (day_date DATE PRIMARY KEY, day_key INT NOT NULL);
      WITH digits(n) AS (SELECT n FROM (VALUES(0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) v(n)),
      dates AS (SELECT DATEADD(DAY,a.n+10*b.n+100*c.n+1000*d.n,@first_day) AS day_date
          FROM digits a CROSS JOIN digits b CROSS JOIN digits c CROSS JOIN (VALUES(0),(1)) d(n))
      INSERT #ops_days
      SELECT day_date,DATEDIFF(DAY,'20200101',day_date) FROM dates WHERE day_date<@today;

      -- Báo cáo cũng đếm khách hàng và thú cưng mới theo ngày tạo.
      DECLARE @registrations TABLE (email NVARCHAR(100) PRIMARY KEY, ho_ten NVARCHAR(100), ngay_tao DATE);
      INSERT @registrations
      SELECT CONCAT(N'baocao.thang',CONVERT(CHAR(6),d.day_date,112),N'.',v.n,N'@petcare.example'),
          CONCAT(N'Khách demo ',CONVERT(CHAR(7),d.day_date,126),N' - ',v.n),d.day_date
      FROM #ops_days d CROSS JOIN (VALUES(1),(2),(3),(4),(5)) v(n)
      WHERE DAY(d.day_date)=1 AND v.n<=2+(YEAR(d.day_date)+MONTH(d.day_date))%4;

      INSERT dbo.TaiKhoan(ho_ten,thu_dien_tu,mat_khau_bam,vai_tro,ngay_tao)
      SELECT r.ho_ten,r.email,@hash,'CUSTOMER',r.ngay_tao
      FROM @registrations r
      WHERE NOT EXISTS(SELECT 1 FROM dbo.TaiKhoan u WHERE u.thu_dien_tu=r.email);

      INSERT dbo.ThuCung(ma_chu_so_huu,ten,loai_thu_cung,ngay_sinh,ngay_tao)
      SELECT u.ma_tai_khoan,N'Bé Bông',N'Mèo',DATEADD(YEAR,-1,r.ngay_tao),r.ngay_tao
      FROM @registrations r JOIN dbo.TaiKhoan u ON u.thu_dien_tu=r.email
      WHERE u.vai_tro='CUSTOMER' AND NOT EXISTS (
          SELECT 1 FROM dbo.ThuCung t WHERE t.ma_chu_so_huu=u.ma_tai_khoan AND t.ten=N'Bé Bông');

      CREATE TABLE #ops_batch (
          row_id INT IDENTITY PRIMARY KEY, customer_id INT, pet_id INT, start_at DATETIME2,
          finish_at DATETIME2, service_id INT NULL, price DECIMAL(12,2), variant INT, appointment_id INT NULL
      );
      INSERT #ops_batch(customer_id,pet_id,start_at,finish_at,service_id,price,variant)
      SELECT p.customer_id,p.pet_id,slot.start_at,DATEADD(MINUTE,s.duration_minutes,slot.start_at),
          s.service_id,s.price,d.day_key*5+v.n
      FROM #ops_days d JOIN dbo.GioMoCua h ON h.thu_trong_tuan=(DATEDIFF(DAY,'19000107',d.day_date)%7+7)%7
      CROSS JOIN (VALUES(0),(1),(2),(3)) v(n)
      CROSS APPLY (SELECT DATEADD(MINUTE,DATEDIFF(MINUTE,CONVERT(TIME,'00:00'),h.gio_mo_cua)
          +120*v.n,CONVERT(DATETIME2,d.day_date)) AS start_at) slot
      JOIN @pets p ON p.slot=(d.day_key+v.n)%6+1
      JOIN @services s ON s.slot=(d.day_key+v.n)%@service_count+1
      WHERE h.da_dong_cua=0 AND v.n<2+d.day_key%3
          AND 120*v.n+s.duration_minutes<=DATEDIFF(MINUTE,h.gio_mo_cua,h.gio_dong_cua)
          AND NOT EXISTS (SELECT 1 FROM dbo.LichHen a JOIN dbo.ChiTietLichHen l ON l.ma_lich_hen=a.ma_lich_hen
              WHERE a.ma_thu_cung=p.pet_id AND l.ma_nhan_vien=@staff AND l.bat_dau_du_kien=slot.start_at);

      INSERT #ops_batch(customer_id,pet_id,start_at,finish_at,service_id,price,variant)
      SELECT p.customer_id,p.pet_id,DATEADD(HOUR,10,CONVERT(DATETIME2,d.day_date)),
          DATEADD(HOUR,34,CONVERT(DATETIME2,d.day_date)),NULL,@rate,d.day_key*5+4
      FROM #ops_days d JOIN @pets p ON p.slot=d.day_key%5+1
      WHERE d.day_key%7=0 AND DATEADD(DAY,1,d.day_date)<@today
          AND NOT EXISTS (SELECT 1 FROM dbo.LichHen a WHERE a.ma_thu_cung=p.pet_id
              AND a.ma_phong=@room AND a.ngay_nhan_phong=d.day_date);

      IF NOT EXISTS(SELECT 1 FROM #ops_batch)
      BEGIN
          COMMIT;
          SELECT 0 AS lich_hen_moi, 0 AS giao_dich_moi;
          RETURN;
      END;

      INSERT dbo.CaLamViec(ma_nhan_vien,ngay_lam_viec,gio_bat_dau,gio_ket_thuc)
      SELECT @staff,CONVERT(DATE,b.start_at),MIN(CONVERT(TIME,b.start_at)),MAX(CONVERT(TIME,b.finish_at))
      FROM #ops_batch b WHERE b.service_id IS NOT NULL
          AND NOT EXISTS(SELECT 1 FROM dbo.CaLamViec c WHERE c.ma_nhan_vien=@staff
              AND c.ngay_lam_viec=CONVERT(DATE,b.start_at))
      GROUP BY CONVERT(DATE,b.start_at);

      CREATE TABLE #ops_created (row_id INT PRIMARY KEY, appointment_id INT);
      MERGE dbo.LichHen AS target
      USING #ops_batch AS b ON 1=0
      WHEN NOT MATCHED THEN INSERT(ma_khach_hang,ma_thu_cung,loai_lich_hen,trang_thai,tien_tam_tinh,ngay_tao)
          VALUES(b.customer_id,b.pet_id,CASE WHEN b.service_id IS NULL THEN 'BOARDING' ELSE 'SERVICE' END,
              'DRAFT',b.price,DATEADD(MINUTE,-30,b.start_at))
      OUTPUT b.row_id,inserted.ma_lich_hen INTO #ops_created;
      UPDATE b SET appointment_id=c.appointment_id FROM #ops_batch b JOIN #ops_created c ON c.row_id=b.row_id;
      CREATE UNIQUE INDEX IX_ops_batch_appointment ON #ops_batch(appointment_id);

      INSERT dbo.ChiTietLichHen(ma_lich_hen,ma_dich_vu,ma_nhan_vien,bat_dau_du_kien,ket_thuc_du_kien,gia_khi_dat)
      SELECT appointment_id,service_id,@staff,start_at,finish_at,price FROM #ops_batch WHERE service_id IS NOT NULL;

      INSERT dbo.BoardingDetails(ma_lich_hen,ma_phong,ngay_nhan_phong,ngay_tra_phong,gia_moi_ngay_khi_dat)
      SELECT appointment_id,@room,CONVERT(DATE,start_at),CONVERT(DATE,finish_at),price
      FROM #ops_batch WHERE service_id IS NULL;

      -- Chốt từng loại lịch riêng. Giới hạn số lịch đang mở cùng lúc khi trigger kiểm tra trùng.
      DECLARE @boarding BIT=0;
      CREATE TABLE #ops_active (appointment_id INT PRIMARY KEY, variant INT);
      WHILE @boarding IS NOT NULL
      BEGIN
          DECLARE @last_appointment INT=0;
          WHILE 1=1
          BEGIN
              DELETE FROM #ops_active;
              INSERT #ops_active
              SELECT TOP(256) appointment_id,variant FROM #ops_batch
              WHERE appointment_id>@last_appointment
                  AND CASE WHEN service_id IS NULL THEN 1 ELSE 0 END=@boarding
              ORDER BY appointment_id;
              IF @@ROWCOUNT=0 BREAK;
              SELECT @last_appointment=MAX(appointment_id) FROM #ops_active;

              UPDATE a SET trang_thai='PENDING'
              FROM dbo.LichHen a JOIN #ops_active b ON b.appointment_id=a.ma_lich_hen;

              UPDATE a SET trang_thai=CASE b.variant%13 WHEN 0 THEN 'CANCELLED' WHEN 1 THEN 'NO_SHOW' END,
                  ly_do_huy=CASE WHEN b.variant%13=0 THEN N'Khách đổi kế hoạch (demo báo cáo)' END
              FROM dbo.LichHen a JOIN #ops_active b ON b.appointment_id=a.ma_lich_hen
              WHERE a.trang_thai='PENDING' AND b.variant%13 IN (0,1);

              UPDATE a SET trang_thai='CONFIRMED' FROM dbo.LichHen a JOIN #ops_active b ON b.appointment_id=a.ma_lich_hen
              WHERE a.trang_thai='PENDING';
              UPDATE a SET trang_thai='CHECKED_IN' FROM dbo.LichHen a JOIN #ops_active b ON b.appointment_id=a.ma_lich_hen
              WHERE a.trang_thai='CONFIRMED';
              UPDATE l SET trang_thai_chi_tiet=CASE WHEN a.trang_thai='CHECKED_IN' THEN 'COMPLETED' ELSE 'CANCELLED' END
              FROM dbo.ChiTietLichHen l JOIN #ops_active b ON b.appointment_id=l.ma_lich_hen
              JOIN dbo.LichHen a ON a.ma_lich_hen=l.ma_lich_hen
              WHERE a.trang_thai IN ('CHECKED_IN','CANCELLED','NO_SHOW');
              UPDATE a SET trang_thai='COMPLETED',
                  nhan_phong_thuc_te=CASE WHEN b.service_id IS NULL THEN b.start_at END,
                  tra_phong_thuc_te=CASE WHEN b.service_id IS NULL THEN b.finish_at END
              FROM dbo.LichHen a JOIN #ops_active stage ON stage.appointment_id=a.ma_lich_hen
              JOIN #ops_batch b ON b.appointment_id=stage.appointment_id WHERE a.trang_thai='CHECKED_IN';
          END;
          SET @boarding=CASE WHEN @boarding=0 THEN 1 END;
      END;

      CREATE TABLE #ops_charges (payment_id INT PRIMARY KEY, appointment_id INT);
      INSERT dbo.ThanhToan(ma_lich_hen,so_tien,phuong_thuc,trang_thai,thanh_toan_luc,ma_tham_chieu_giao_dich)
      OUTPUT inserted.ma_thanh_toan,inserted.ma_lich_hen INTO #ops_charges
      SELECT b.appointment_id,CASE WHEN b.variant%11=2 AND b.price>=0.02 THEN ROUND(b.price/2,2) ELSE b.price END,
          CASE WHEN b.variant%2=0 THEN 'CASH' ELSE 'ONLINE' END,
          CASE WHEN a.trang_thai='NO_SHOW' THEN 'FAILED' WHEN b.variant%11=3 THEN 'PENDING' ELSE 'PAID' END,
          CASE WHEN a.trang_thai<>'NO_SHOW' AND b.variant%11<>3 THEN b.start_at END,
          CASE WHEN b.variant%2=1 THEN CONCAT(N'BC-DEMO-',b.appointment_id) END
      FROM #ops_batch b JOIN dbo.LichHen a ON a.ma_lich_hen=b.appointment_id
      WHERE b.variant%11<>4;

      INSERT dbo.ThanhToan(ma_lich_hen,so_tien,phuong_thuc,trang_thai,thanh_toan_luc,
          ma_tham_chieu_giao_dich,loai_thanh_toan,ma_thanh_toan_goc)
      SELECT p.ma_lich_hen,p.so_tien,p.phuong_thuc,'PAID',DATEADD(MINUTE,30,p.thanh_toan_luc),
          CASE WHEN p.phuong_thuc='ONLINE' THEN CONCAT(p.ma_tham_chieu_giao_dich,N'-HT') END,
          'REFUND',p.ma_thanh_toan
      FROM #ops_charges c JOIN dbo.ThanhToan p ON p.ma_thanh_toan=c.payment_id
      JOIN dbo.LichHen a ON a.ma_lich_hen=c.appointment_id
      WHERE p.trang_thai='PAID' AND a.trang_thai='CANCELLED';
      DECLARE @refunds INT=@@ROWCOUNT;

      INSERT dbo.Reviews(ma_lich_hen,ma_khach_hang,diem_danh_gia,nhan_xet,ngay_tao)
      SELECT b.appointment_id,b.customer_id,3+b.variant%3,N'Đánh giá mẫu cho báo cáo vận hành.',b.finish_at
      FROM #ops_batch b JOIN dbo.LichHen a ON a.ma_lich_hen=b.appointment_id
      WHERE a.trang_thai='COMPLETED' AND b.variant%4=0;

      EXEC dbo.AssertPetCareIntegrity;
      COMMIT;
      SELECT COUNT(*) AS lich_hen_moi, (SELECT COUNT(*) FROM #ops_charges)+@refunds AS giao_dich_moi
      FROM #ops_batch;
  END TRY
  BEGIN CATCH
      IF XACT_STATE()<>0 ROLLBACK;
      THROW;
  END CATCH;
