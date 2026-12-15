-- Bản đã sửa lỗi SQL Server 8158.
-- Chạy sau petcare_operations_sample_data.sql trên database demo.
-- Tạo 3 lịch đang xử lý và các cặp thu/hoàn tiền qua 6 kỳ gần nhất.
USE [PetCare];
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;

BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.AcquirePetCareLock;

    DECLARE @today DATE=CONVERT(DATE,SYSUTCDATETIME() AT TIME ZONE 'UTC' AT TIME ZONE 'SE Asia Standard Time');
    DECLARE @week DATE=DATEADD(DAY,-(DATEDIFF(DAY,'19000101',@today)%7),@today);
    DECLARE @month DATE=DATEFROMPARTS(YEAR(@today),MONTH(@today),1);
    DECLARE @staff INT, @customer INT, @pet INT, @service INT, @minutes INT, @price DECIMAL(12,2);
    SELECT @staff=ma_tai_khoan FROM dbo.TaiKhoan
    WHERE thu_dien_tu=N'nhanvien.baocao@petcare.example' AND vai_tro='STAFF' AND dang_hoat_dong=1;
    SELECT TOP(1) @customer=u.ma_tai_khoan,@pet=p.ma_thu_cung
    FROM dbo.TaiKhoan u JOIN dbo.ThuCung p ON p.ma_chu_so_huu=u.ma_tai_khoan
    WHERE u.thu_dien_tu=N'baocao.demo1@petcare.example' AND u.vai_tro='CUSTOMER' AND u.dang_hoat_dong=1
    ORDER BY p.ma_thu_cung;
    SELECT TOP(1) @service=s.ma_dich_vu,@minutes=s.thoi_luong_phut,@price=s.gia
    FROM dbo.DichVu s JOIN dbo.KyNangNhanVien k ON k.ma_dich_vu=s.ma_dich_vu
    WHERE k.ma_nhan_vien=@staff AND s.dang_hoat_dong=1 AND s.nhom_dich_vu<>'BOARDING'
        AND s.gia>0 AND s.thoi_luong_phut BETWEEN 1 AND 120
    ORDER BY s.thoi_luong_phut,s.ma_dich_vu;
    IF @pet IS NULL OR @service IS NULL THROW 51230, N'Cần chạy dữ liệu mẫu báo cáo trước.',1;

    DECLARE @cases TABLE(id INT PRIMARY KEY, final_status VARCHAR(20), first_day DATE, last_day DATE,
        charge_at DATETIME2 NULL, refund_at DATETIME2 NULL, marker NVARCHAR(100));
    INSERT @cases
    SELECT v.case_id,v.final_status,@today,DATEADD(DAY,6,@today),NULL,NULL,
        CONCAT(N'[DEMO-CA] ',CONVERT(CHAR(8),@week,112),N'-',v.case_id)
    FROM (VALUES
        (1,'IN_PROGRESS'),
        (2,'CONFIRMED'),
        (3,'PENDING')
    ) AS v(case_id,final_status);

    INSERT @cases
    SELECT 3+v.n,'CANCELLED',DATEADD(DAY,-7,q.boundary),DATEADD(DAY,-1,q.boundary),
        DATEADD(HOUR,-8,CONVERT(DATETIME2,q.boundary)),DATEADD(HOUR,10,CONVERT(DATETIME2,q.boundary)),
        CONCAT(N'BC-KY-',CONVERT(CHAR(6),q.boundary,112))
    FROM (VALUES(1),(2),(3),(4),(5),(6)) v(n)
    CROSS APPLY (SELECT DATEADD(MONTH,CASE WHEN @today=@month THEN -v.n ELSE 1-v.n END,@month)) q(boundary);

    DECLARE @items dbo.ServiceBookingItems;
    DECLARE @case INT=1,@last_case INT=(SELECT MAX(id) FROM @cases),@new_bookings INT=0,@new_refunds INT=0;
    WHILE @case<=@last_case
    BEGIN
        DECLARE @status VARCHAR(20),@from DATE,@to DATE,@charge_at DATETIME2,@refund_at DATETIME2,@marker NVARCHAR(100)=NULL;
        SELECT @status=final_status,@from=first_day,@to=last_day,@charge_at=charge_at,@refund_at=refund_at,@marker=marker
        FROM @cases WHERE id=@case;
        IF @marker IS NOT NULL AND NOT EXISTS(SELECT 1 FROM dbo.ThongBao WHERE ma_tai_khoan=@customer AND noi_dung=@marker)
        BEGIN
            DECLARE @day DATE=NULL,@start DATETIME2=NULL,@finish DATETIME2=NULL;
            SELECT TOP(1) @day=d.work_day,@start=t.start_at,@finish=t.finish_at
            FROM (VALUES(0),(1),(2),(3),(4),(5),(6)) dd(n)
            CROSS APPLY (SELECT DATEADD(DAY,dd.n,@from)) d(work_day)
            JOIN dbo.GioMoCua h ON h.thu_trong_tuan=DATEDIFF(DAY,'19000107',d.work_day)%7
            CROSS JOIN (VALUES(0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11)) ss(n)
            CROSS APPLY (SELECT DATEADD(MINUTE,DATEDIFF(MINUTE,CONVERT(TIME,'00:00'),h.gio_mo_cua)+60*ss.n,
                CONVERT(DATETIME2,d.work_day))) st(start_at)
            CROSS APPLY (SELECT st.start_at,DATEADD(MINUTE,@minutes,st.start_at)) t(start_at,finish_at)
            WHERE d.work_day<=@to AND h.da_dong_cua=0
                AND 60*ss.n+@minutes<=DATEDIFF(MINUTE,h.gio_mo_cua,h.gio_dong_cua)
                AND (NOT EXISTS(SELECT 1 FROM dbo.CaLamViec c WHERE c.ma_nhan_vien=@staff AND c.ngay_lam_viec=d.work_day)
                    OR EXISTS(SELECT 1 FROM dbo.CaLamViec c WHERE c.ma_nhan_vien=@staff AND c.ngay_lam_viec=d.work_day
                        AND c.gio_bat_dau<=CONVERT(TIME,t.start_at) AND c.gio_ket_thuc>=CONVERT(TIME,t.finish_at)))
                AND NOT EXISTS (SELECT 1 FROM dbo.ChiTietLichHen l JOIN dbo.LichHen a ON a.ma_lich_hen=l.ma_lich_hen
                    WHERE (l.ma_nhan_vien=@staff OR a.ma_thu_cung=@pet)
                        AND a.trang_thai IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS')
                        AND l.trang_thai_chi_tiet<>'CANCELLED'
                        AND l.bat_dau_du_kien<t.finish_at AND l.ket_thuc_du_kien>t.start_at)
                AND NOT EXISTS(SELECT 1 FROM dbo.LichHen a WHERE a.ma_thu_cung=@pet
                    AND a.trang_thai IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS')
                    AND CONVERT(DATETIME2,a.ngay_nhan_phong)<t.finish_at
                    AND CONVERT(DATETIME2,a.ngay_tra_phong)>t.start_at)
            ORDER BY CASE WHEN @charge_at IS NULL THEN dd.n ELSE -dd.n END,ss.n;
            IF @start IS NULL THROW 51231,N'Không tìm thấy khung giờ phù hợp cho ca mẫu.',1;

            IF NOT EXISTS(SELECT 1 FROM dbo.CaLamViec WHERE ma_nhan_vien=@staff AND ngay_lam_viec=@day)
                INSERT dbo.CaLamViec(ma_nhan_vien,ngay_lam_viec,gio_bat_dau,gio_ket_thuc)
                SELECT @staff,@day,gio_mo_cua,gio_dong_cua FROM dbo.GioMoCua
                WHERE thu_trong_tuan=DATEDIFF(DAY,'19000107',@day)%7;

            DELETE FROM @items;
            INSERT @items VALUES(@service,@staff,@start,@finish);
            DECLARE @appointment INT;
            EXEC dbo.BookServiceAppointment @customer,@pet,@items,NULL,@appointment OUTPUT;
            IF @status IN ('CONFIRMED','IN_PROGRESS') EXEC dbo.SetAppointmentStatus @appointment,'CONFIRMED';
            IF @status='IN_PROGRESS'
            BEGIN
                EXEC dbo.SetAppointmentStatus @appointment,'CHECKED_IN';
                EXEC dbo.SetAppointmentStatus @appointment,'IN_PROGRESS';
            END;

            DECLARE @created DATETIME2=DATEADD(MINUTE,-30,@start);
            IF @charge_at IS NOT NULL
            BEGIN
                EXEC dbo.SetAppointmentStatus @appointment,'CANCELLED',N'Khách đổi kế hoạch (demo hoàn tiền khác kỳ).';
                DECLARE @payment INT,@refund INT,@key UNIQUEIDENTIFIER=NEWID(),@refund_key UNIQUEIDENTIFIER=NEWID(),
                    @refund_ref NVARCHAR(100)=CONCAT(@marker,N'-HT');
                EXEC dbo.RecordPayment @appointment,@price,'ONLINE',@key,@payment OUTPUT,@transaction_ref=@marker;
                UPDATE dbo.ThanhToan SET trang_thai='PAID',thanh_toan_luc=@charge_at WHERE ma_thanh_toan=@payment;
                EXEC dbo.RecordPayment @appointment,@price,'ONLINE',@refund_key,@refund OUTPUT,'REFUND',@payment,@refund_ref;
                UPDATE dbo.ThanhToan SET trang_thai='PAID',thanh_toan_luc=@refund_at WHERE ma_thanh_toan=@refund;
                SET @new_refunds+=1;
            END
            ELSE IF @created>SYSDATETIME() SET @created=SYSDATETIME();
            UPDATE dbo.LichHen SET ngay_tao=@created WHERE ma_lich_hen=@appointment;
            INSERT dbo.ThongBao(ma_tai_khoan,ma_lich_hen,loai,kenh,noi_dung,trang_thai,ngay_tao)
            VALUES(@customer,@appointment,'OTHER','PUSH',@marker,'SENT',@created);
            SET @new_bookings+=1;
        END;
        SET @case+=1;
    END;

    EXEC dbo.AssertPetCareIntegrity;
    COMMIT;
    SELECT @new_bookings-@new_refunds AS lich_dang_xu_ly_moi,@new_refunds AS cap_thu_hoan_khac_thang_moi;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK;
    THROW;
END CATCH;
