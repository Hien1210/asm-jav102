/*
PetCare — Dữ liệu mẫu

Chạy một lần sau petcare.sql trên database demo. File gồm dữ liệu cơ bản, lịch sử báo cáo nhiều kỳ và các ca vận hành bổ sung. Chạy lại cùng kỳ không tạo trùng.

Tài khoản đăng nhập
- Quản trị viên: admin@petcare.vn / Admin@123
- Nhân viên: staff@petcare.vn / Staff@123
- Nhân viên phụ trách lịch mẫu: lich.demo@petcare.example / PetCareDemo2026!
- Khách hàng: khach.demo@petcare.example / PetCareDemo2026!
- Sáu khách hàng bổ sung: khach.demo1@petcare.example đến khach.demo6@petcare.example.
  Cả sáu dùng mật khẩu PetCareDemo2026!.

Dữ liệu mẫu cơ bản
- 10 tài khoản (1 quản trị viên, 2 nhân viên, 7 khách hàng) và 8 thú cưng.
- 6 dịch vụ, 3 combo, 5 phòng lưu trú, giờ mở cửa 7 ngày và 70 ca trực.
- 58 lịch/hóa đơn: 42 lịch dịch vụ (lẻ, nhiều dịch vụ, combo) và 16 lịch lưu trú.
- 52 giao dịch tiền mặt/online, gồm 8 khoản hoàn tiền. Có thanh toán đủ,
  thanh toán một phần, chờ thanh toán, thất bại và hóa đơn chưa có giao dịch.
- 13 đánh giá và 29 thông báo.
- Ngày lịch và giao dịch được tính theo ngày chạy script để thử lọc báo cáo.

Dữ liệu báo cáo bổ sung
- Lịch sử hoạt động của ba năm trước và năm hiện tại đến hôm qua theo giờ Việt Nam.
- Ba lịch đang xử lý trong 7 ngày tới và sáu cặp thu cuối tháng, hoàn đầu tháng sau.
*/

USE [PetCare];

GO

-- 5. Tạo sẵn tài khoản ADMIN và STAFF mẫu (mật khẩu đã mã hóa BCrypt)
--    - Admin: admin@petcare.vn / 0900000001 | Mật khẩu: Admin@123
--    - Staff: staff@petcare.vn / 0900000002 | Mật khẩu: Staff@123
IF NOT EXISTS (SELECT 1 FROM dbo.TaiKhoan WHERE thu_dien_tu = N'admin@petcare.vn')
BEGIN
    INSERT INTO dbo.TaiKhoan (ho_ten, thu_dien_tu, so_dien_thoai, mat_khau_bam, vai_tro, dang_hoat_dong)
    VALUES (
        N'Quản Trị Viên PetCare',
        N'admin@petcare.vn',
        N'0900000001',
        N'$2a$12$qLe67BZDZTzjw6fvEVfAcOs.05XjpDI2u1iT25JWLQQuZrBLZE2Yi',
        'ADMIN',
        1
    );
END;

IF NOT EXISTS (SELECT 1 FROM dbo.TaiKhoan WHERE thu_dien_tu = N'staff@petcare.vn')
BEGIN
    INSERT INTO dbo.TaiKhoan (ho_ten, thu_dien_tu, so_dien_thoai, mat_khau_bam, vai_tro, dang_hoat_dong)
    VALUES (
        N'Chuyên Viên Grooming',
        N'staff@petcare.vn',
        N'0900000002',
        N'$2a$12$Yq69sM4r.bauw25QvaPvgeonUfIe.HwSLkJdnvS7mfmgid7Y/kSzK',
        'STAFF',
        1
    );
END;
GO

-- ============== 5. IDEMPOTENT DEMO SEED DATA FOR FULL CUSTOMER FLOWS ==============
IF NOT EXISTS (SELECT 1 FROM dbo.GioMoCua)
BEGIN
    INSERT INTO dbo.GioMoCua(thu_trong_tuan, gio_mo_cua, gio_dong_cua, da_dong_cua) VALUES
    (0,'08:00','20:30',0),
    (1,'08:00','20:30',0),
    (2,'08:00','20:30',0),
    (3,'08:00','20:30',0),
    (4,'08:00','20:30',0),
    (5,'08:00','20:30',0),
    (6,'08:00','20:30',0);
END;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.DichVu WHERE ten = N'Grooming & Tắm sấy')
    INSERT INTO dbo.DichVu(ten, mo_ta, nhom_dich_vu, thoi_luong_phut, gia, dang_hoat_dong)
    VALUES (N'Grooming & Tắm sấy', N'Làm sạch sâu với sữa tắm thảo mộc hữu cơ, sấy phồng và xịt dưỡng tinh dầu.', 'GROOMING', 45, 150000, 1);

IF NOT EXISTS (SELECT 1 FROM dbo.DichVu WHERE ten = N'Cắt tỉa tạo kiểu chuẩn Salon')
    INSERT INTO dbo.DichVu(ten, mo_ta, nhom_dich_vu, thoi_luong_phut, gia, dang_hoat_dong)
    VALUES (N'Cắt tỉa tạo kiểu chuẩn Salon', N'Tạo form dáng theo yêu cầu (Teddy Bear, Bichon, Corgi...) bởi Master Groomer.', 'GROOMING', 90, 280000, 1);

IF NOT EXISTS (SELECT 1 FROM dbo.DichVu WHERE ten = N'Spa thảo dược & Chăm sóc da')
    INSERT INTO dbo.DichVu(ten, mo_ta, nhom_dich_vu, thoi_luong_phut, gia, dang_hoat_dong)
    VALUES (N'Spa thảo dược & Chăm sóc da', N'Ủ bùn khoáng và tinh chất Collagen giúp dịu da nhạy cảm, phục hồi lông mượt.', 'GROOMING', 60, 350000, 1);

IF NOT EXISTS (SELECT 1 FROM dbo.DichVu WHERE ten = N'Vệ sinh tai & cắt mài móng')
    INSERT INTO dbo.DichVu(ten, mo_ta, nhom_dich_vu, thoi_luong_phut, gia, dang_hoat_dong)
    VALUES (N'Vệ sinh tai & cắt mài móng', N'Nhổ lông tai êm ái, làm sạch ống tai thảo dược, cắt mài nhẵn móng và vệ sinh bàn chân.', 'GROOMING', 30, 120000, 1);

IF NOT EXISTS (SELECT 1 FROM dbo.DichVu WHERE ten = N'Khám sức khỏe tổng quát')
    INSERT INTO dbo.DichVu(ten, mo_ta, nhom_dich_vu, thoi_luong_phut, gia, dang_hoat_dong)
    VALUES (N'Khám sức khỏe tổng quát', N'Tầm soát da lông, tai, răng miệng, cân nặng và tư vấn chế độ dinh dưỡng cho bé.', 'MEDICAL', 30, 180000, 1);

IF NOT EXISTS (SELECT 1 FROM dbo.DichVu WHERE ten = N'Tiêm phòng vaccine định kỳ')
    INSERT INTO dbo.DichVu(ten, mo_ta, nhom_dich_vu, thoi_luong_phut, gia, dang_hoat_dong)
    VALUES (N'Tiêm phòng vaccine định kỳ', N'Tiêm vaccine phòng bệnh tiêu chuẩn theo phác đồ thú y và theo dõi sau tiêm.', 'VACCINATION', 30, 250000, 1);
GO

-- Seed Combos + ComboServices
DECLARE @svcBath INT = (SELECT TOP 1 ma_dich_vu FROM dbo.DichVu WHERE ten = N'Grooming & Tắm sấy');
DECLARE @svcCut INT = (SELECT TOP 1 ma_dich_vu FROM dbo.DichVu WHERE ten = N'Cắt tỉa tạo kiểu chuẩn Salon');
DECLARE @svcHygiene INT = (SELECT TOP 1 ma_dich_vu FROM dbo.DichVu WHERE ten = N'Vệ sinh tai & cắt mài móng');
DECLARE @svcExam INT = (SELECT TOP 1 ma_dich_vu FROM dbo.DichVu WHERE ten = N'Khám sức khỏe tổng quát');
DECLARE @svcVac INT = (SELECT TOP 1 ma_dich_vu FROM dbo.DichVu WHERE ten = N'Tiêm phòng vaccine định kỳ');

IF @svcBath IS NOT NULL AND @svcHygiene IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM dbo.GoiDichVu WHERE ten = N'Combo Tắm Sấy & Vệ Sinh Toàn Diện')
BEGIN
    INSERT INTO dbo.GoiDichVu(ten, mo_ta, gia, dang_hoat_dong)
    VALUES (N'Combo Tắm Sấy & Vệ Sinh Toàn Diện', N'Gồm Grooming & Tắm sấy thảo mộc kết hợp Vệ sinh tai & cắt mài móng tiết kiệm 50.000đ.', 220000, 1);
    DECLARE @c1 INT = CONVERT(INT, SCOPE_IDENTITY());
    INSERT INTO dbo.ChiTietGoiDichVu(ma_goi_dich_vu, ma_dich_vu) VALUES (@c1, @svcBath), (@c1, @svcHygiene);
END;

IF @svcBath IS NOT NULL AND @svcCut IS NOT NULL AND @svcHygiene IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM dbo.GoiDichVu WHERE ten = N'Combo Spa & Cắt Tỉa Chuẩn Salon')
BEGIN
    INSERT INTO dbo.GoiDichVu(ten, mo_ta, gia, dang_hoat_dong)
    VALUES (N'Combo Spa & Cắt Tỉa Chuẩn Salon', N'Trọn gói Tắm sấy thảo mộc, Cắt tỉa tạo kiểu và Vệ sinh tai móng ưu đãi.', 490000, 1);
    DECLARE @c2 INT = CONVERT(INT, SCOPE_IDENTITY());
    INSERT INTO dbo.ChiTietGoiDichVu(ma_goi_dich_vu, ma_dich_vu) VALUES (@c2, @svcBath), (@c2, @svcCut), (@c2, @svcHygiene);
END;

IF @svcExam IS NOT NULL AND @svcVac IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM dbo.GoiDichVu WHERE ten = N'Combo Khám & Tiêm Phòng Định Kỳ')
BEGIN
    INSERT INTO dbo.GoiDichVu(ten, mo_ta, gia, dang_hoat_dong)
    VALUES (N'Combo Khám & Tiêm Phòng Định Kỳ', N'Kiểm tra sức khỏe tổng quát kết hợp tiêm phòng vaccine định kỳ an toàn.', 380000, 1);
    DECLARE @c3 INT = CONVERT(INT, SCOPE_IDENTITY());
    INSERT INTO dbo.ChiTietGoiDichVu(ma_goi_dich_vu, ma_dich_vu) VALUES (@c3, @svcExam), (@c3, @svcVac);
END;
GO

-- Seed Boarding Rooms
IF NOT EXISTS (SELECT 1 FROM dbo.PhongLuuTru WHERE ky_hieu_phong = N'STD-01')
    INSERT INTO dbo.PhongLuuTru(ky_hieu_phong, loai_phong, gia_moi_ngay, trang_thai) VALUES (N'STD-01', N'Phòng Tiêu chuẩn (Chó/Mèo < 8kg)', 200000, 'AVAILABLE');
IF NOT EXISTS (SELECT 1 FROM dbo.PhongLuuTru WHERE ky_hieu_phong = N'STD-02')
    INSERT INTO dbo.PhongLuuTru(ky_hieu_phong, loai_phong, gia_moi_ngay, trang_thai) VALUES (N'STD-02', N'Phòng Tiêu chuẩn (Chó/Mèo < 8kg)', 200000, 'AVAILABLE');
IF NOT EXISTS (SELECT 1 FROM dbo.PhongLuuTru WHERE ky_hieu_phong = N'DLX-01')
    INSERT INTO dbo.PhongLuuTru(ky_hieu_phong, loai_phong, gia_moi_ngay, trang_thai) VALUES (N'DLX-01', N'Phòng Deluxe (Chó cỡ trung 8-20kg)', 320000, 'AVAILABLE');
IF NOT EXISTS (SELECT 1 FROM dbo.PhongLuuTru WHERE ky_hieu_phong = N'VIP-01')
    INSERT INTO dbo.PhongLuuTru(ky_hieu_phong, loai_phong, gia_moi_ngay, trang_thai) VALUES (N'VIP-01', N'Phòng VIP Camera 24/7 (Mọi kích cỡ)', 480000, 'AVAILABLE');
GO

-- Ensure active STAFF members have skills for all active non-boarding services and shifts for the next 14 days
DECLARE @staffId INT;
DECLARE staff_cursor CURSOR LOCAL FAST_FORWARD FOR
    SELECT ma_tai_khoan FROM dbo.TaiKhoan WHERE vai_tro = 'STAFF' AND dang_hoat_dong = 1;

OPEN staff_cursor;
FETCH NEXT FROM staff_cursor INTO @staffId;
WHILE @@FETCH_STATUS = 0
BEGIN
    INSERT INTO dbo.KyNangNhanVien(ma_nhan_vien, ma_dich_vu)
    SELECT @staffId, s.ma_dich_vu
    FROM dbo.DichVu s
    WHERE s.dang_hoat_dong = 1 AND s.nhom_dich_vu <> 'BOARDING'
      AND NOT EXISTS (SELECT 1 FROM dbo.KyNangNhanVien sk WHERE sk.ma_nhan_vien = @staffId AND sk.ma_dich_vu = s.ma_dich_vu);

    DECLARE @d INT = 0;
    WHILE @d < 14
    BEGIN
        DECLARE @workDate DATE = DATEADD(DAY, @d, CAST(SYSDATETIME() AS DATE));
        IF NOT EXISTS (SELECT 1 FROM dbo.CaLamViec WHERE ma_nhan_vien = @staffId AND ngay_lam_viec = @workDate)
        BEGIN
            INSERT INTO dbo.CaLamViec(ma_nhan_vien, ngay_lam_viec, gio_bat_dau, gio_ket_thuc)
            VALUES (@staffId, @workDate, '08:00', '20:00');
        END;
        SET @d = @d + 1;
    END;

    FETCH NEXT FROM staff_cursor INTO @staffId;
END;
CLOSE staff_cursor;
DEALLOCATE staff_cursor;
GO

-- Dữ liệu demo cho PetCare cục bộ. Chạy sau khi cài schema và các migration.
USE [PetCare];
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.AcquirePetCareLock;

    -- Tài khoản này là dấu mốc cho bộ giao dịch demo đã tạo trong cùng transaction.
    DECLARE @email NVARCHAR(100) = N'khach.demo@petcare.example';
    IF NOT EXISTS (SELECT 1 FROM dbo.TaiKhoan WHERE thu_dien_tu = @email)
    BEGIN
        INSERT dbo.TaiKhoan (ho_ten, thu_dien_tu, mat_khau_bam, vai_tro)
        VALUES (N'Nguyễn Minh An (Demo)', @email,
            N'$2a$10$td49U4CWtR96ZKZiGXyg0.3Lty4ueztfMluYEZKhFX25fDqavOpZy', 'CUSTOMER');

        DECLARE @customerId INT = CONVERT(INT, SCOPE_IDENTITY());
        INSERT dbo.ThuCung (ma_chu_so_huu, ten, loai_thu_cung, giong, can_nang_kg, ngay_sinh)
        VALUES (@customerId, N'Bông', N'Chó', N'Poodle', 5.20, '20230310');

        DECLARE @dogId INT = CONVERT(INT, SCOPE_IDENTITY());
        INSERT dbo.ThuCung (ma_chu_so_huu, ten, loai_thu_cung, giong, can_nang_kg, ngay_sinh)
        VALUES (@customerId, N'Míu', N'Mèo', N'Mèo ta', 3.80, '20240915');

        DECLARE @catId INT = CONVERT(INT, SCOPE_IDENTITY());
        DECLARE @roomId INT = (SELECT ma_phong FROM dbo.PhongLuuTru WHERE ky_hieu_phong = N'STD-01');
        DECLARE @vipRoomId INT = (SELECT ma_phong FROM dbo.PhongLuuTru WHERE ky_hieu_phong = N'VIP-01');
        DECLARE @today DATE = CAST(SYSDATETIME() AS DATE);
        DECLARE @pastIn DATE = DATEADD(DAY, -7, @today), @pastOut DATE = DATEADD(DAY, -5, @today);
        DECLARE @futureIn DATE = DATEADD(DAY, 2, @today), @futureOut DATE = DATEADD(DAY, 4, @today);
        DECLARE @completedId INT, @pendingId INT, @paymentId INT;
        DECLARE @paymentKey UNIQUEIDENTIFIER = NEWID();

        EXEC dbo.BookBoardingAppointment @customerId, @dogId, @roomId, @pastIn, @pastOut, @completedId OUTPUT;
        EXEC dbo.SetAppointmentStatus @completedId, 'CONFIRMED';
        EXEC dbo.SetAppointmentStatus @completedId, 'CHECKED_IN';
        WAITFOR DELAY '00:00:00.010';
        EXEC dbo.SetAppointmentStatus @completedId, 'COMPLETED';

        DECLARE @amount DECIMAL(12,2) = (SELECT tien_tam_tinh FROM dbo.LichHen WHERE ma_lich_hen = @completedId);
        EXEC dbo.RecordPayment @completedId, @amount, 'CASH', @paymentKey, @paymentId OUTPUT;
        EXEC dbo.SetPaymentStatus @paymentId, 'PAID';
        EXEC dbo.SubmitReview @completedId, @customerId, 5, N'Phòng sạch, nhân viên chăm sóc Bông rất chu đáo.';

        EXEC dbo.BookBoardingAppointment @customerId, @catId, @vipRoomId, @futureIn, @futureOut, @pendingId OUTPUT;
        INSERT dbo.ThongBao (ma_tai_khoan, ma_lich_hen, loai, kenh, noi_dung, trang_thai)
        VALUES (@customerId, @pendingId, 'OTHER', 'PUSH', N'PetCare đã nhận yêu cầu đặt phòng cho Míu.', 'SENT');
    END;

    COMMIT;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK;
    THROW;
END CATCH;

GO

-- Bộ dữ liệu báo cáo. Tài khoản nhân viên chuyên dụng đánh dấu lần nạp thành công.
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;

BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.AcquirePetCareLock;

    IF NOT EXISTS (SELECT 1 FROM dbo.TaiKhoan WHERE thu_dien_tu = N'lich.demo@petcare.example')
    BEGIN
        DECLARE @today DATE = CAST(SYSDATETIME() AS DATE);
        DECLARE @demoHash NVARCHAR(255) = N'$2a$10$td49U4CWtR96ZKZiGXyg0.3Lty4ueztfMluYEZKhFX25fDqavOpZy';

        INSERT dbo.TaiKhoan (ho_ten, thu_dien_tu, mat_khau_bam, vai_tro)
        VALUES (N'Phạm Ngọc Linh (Demo)', N'lich.demo@petcare.example', @demoHash, 'STAFF');
        DECLARE @staffId INT = CONVERT(INT, SCOPE_IDENTITY());

        INSERT dbo.PhongLuuTru (ky_hieu_phong, loai_phong, gia_moi_ngay, trang_thai)
        VALUES (N'DEMO-01', N'Phòng lưu trú demo', 260000, 'AVAILABLE');
        DECLARE @roomId INT = CONVERT(INT, SCOPE_IDENTITY());

        DECLARE @profiles TABLE (
            slot INT PRIMARY KEY, ho_ten NVARCHAR(100), pet_name NVARCHAR(100),
            loai_thu_cung NVARCHAR(50), giong NVARCHAR(100), can_nang_kg DECIMAL(5,2)
        );
        INSERT @profiles VALUES
            (1, N'Lê Thanh Mai', N'Mochi', N'Mèo', N'Anh lông ngắn', 4.60),
            (2, N'Trần Gia Huy', N'Ken', N'Chó', N'Corgi', 10.30),
            (3, N'Võ Thu Hà', N'Mây', N'Mèo', N'Mèo ta', 3.40),
            (4, N'Đặng Nhật Nam', N'Bắp', N'Chó', N'Poodle', 5.80),
            (5, N'Phan Bảo Ngọc', N'Nâu', N'Chó', N'Pomeranian', 3.90),
            (6, N'Ngô Minh Khang', N'Tôm', N'Mèo', N'Mèo Xiêm', 4.20);

        INSERT dbo.TaiKhoan (ho_ten, thu_dien_tu, mat_khau_bam, vai_tro, ngay_tao)
        SELECT ho_ten, CONCAT(N'khach.demo', slot, N'@petcare.example'),
               @demoHash, 'CUSTOMER', DATEADD(DAY, -45 + slot, @today)
        FROM @profiles;

        DECLARE @customers TABLE (slot INT PRIMARY KEY, ma_khach_hang INT, ma_thu_cung INT);
        INSERT dbo.ThuCung (ma_chu_so_huu, ten, loai_thu_cung, giong, can_nang_kg, ngay_sinh)
        SELECT u.ma_tai_khoan, p.pet_name, p.loai_thu_cung, p.giong, p.can_nang_kg, '20240301'
        FROM @profiles p
        JOIN dbo.TaiKhoan u ON u.thu_dien_tu = CONCAT(N'khach.demo', p.slot, N'@petcare.example');

        INSERT @customers
        SELECT p.slot, u.ma_tai_khoan, pet.ma_thu_cung
        FROM @profiles p
        JOIN dbo.TaiKhoan u ON u.thu_dien_tu = CONCAT(N'khach.demo', p.slot, N'@petcare.example')
        JOIN dbo.ThuCung pet ON pet.ma_chu_so_huu = u.ma_tai_khoan AND pet.ten = p.pet_name;

        INSERT @customers
        SELECT TOP (1) 0, u.ma_tai_khoan, p.ma_thu_cung
        FROM dbo.TaiKhoan u
        JOIN dbo.ThuCung p ON p.ma_chu_so_huu = u.ma_tai_khoan
        WHERE u.thu_dien_tu = N'khach.demo@petcare.example' AND p.ten = N'Bông'
        ORDER BY p.ma_thu_cung;

        IF (SELECT COUNT(*) FROM @customers) <> 7
            THROW 51201, 'PetCare demo customer and pet profiles are incomplete.', 1;

        DECLARE @comboId INT = (SELECT MIN(ma_goi_dich_vu) FROM dbo.GoiDichVu
            WHERE ten = N'Combo Tắm Sấy & Vệ Sinh Toàn Diện' AND dang_hoat_dong = 1);
        DECLARE @services TABLE (slot INT PRIMARY KEY, ma_dich_vu INT, minutes INT);
        INSERT @services
        SELECT ROW_NUMBER() OVER (ORDER BY ma_dich_vu), ma_dich_vu, thoi_luong_phut
        FROM dbo.DichVu
        WHERE dang_hoat_dong = 1 AND ten IN (N'Grooming & Tắm sấy', N'Cắt tỉa tạo kiểu chuẩn Salon',
            N'Spa thảo dược & Chăm sóc da', N'Vệ sinh tai & cắt mài móng',
            N'Khám sức khỏe tổng quát', N'Tiêm phòng vaccine định kỳ');

        IF @comboId IS NULL OR (SELECT COUNT(*) FROM @services) <> 6
            THROW 51202, 'PetCare demo needs its six active services and grooming combo.', 1;

        INSERT dbo.KyNangNhanVien (ma_nhan_vien, ma_dich_vu)
        SELECT @staffId, ma_dich_vu FROM dbo.DichVu WHERE dang_hoat_dong = 1 AND nhom_dich_vu <> 'BOARDING';

        DECLARE @items dbo.ServiceBookingItems;
        DECLARE @i INT = 0;
        WHILE @i < 56
        BEGIN
            DECLARE @day DATE = DATEADD(DAY, @i - 40, @today);
            DECLARE @start DATETIME2 = DATEADD(HOUR, 9, CAST(@day AS DATETIME2));
            DECLARE @checkout DATE = DATEADD(DAY, 1, @day);
            DECLARE @customerId INT, @petId INT, @appointmentId INT;
            SELECT @customerId = ma_khach_hang, @petId = ma_thu_cung FROM @customers WHERE slot = @i % 7;

            INSERT dbo.CaLamViec (ma_nhan_vien, ngay_lam_viec, gio_bat_dau, gio_ket_thuc)
            VALUES (@staffId, @day, '08:00', '20:00');

            IF @i % 4 = 0
                EXEC dbo.BookBoardingAppointment @customerId, @petId, @roomId, @day, @checkout, @appointmentId OUTPUT;
            ELSE
            BEGIN
                DELETE FROM @items;
                DECLARE @selectedCombo INT = CASE WHEN @i % 4 = 1 THEN @comboId END;
                IF @selectedCombo IS NOT NULL
                BEGIN
                    INSERT @items
                    SELECT c.ma_dich_vu, @staffId,
                        DATEADD(MINUTE, CAST(SUM(s.thoi_luong_phut) OVER (ORDER BY c.ma_dich_vu) AS INT) - s.thoi_luong_phut, @start),
                        DATEADD(MINUTE, CAST(SUM(s.thoi_luong_phut) OVER (ORDER BY c.ma_dich_vu) AS INT), @start)
                    FROM dbo.ChiTietGoiDichVu c
                    JOIN dbo.DichVu s ON s.ma_dich_vu = c.ma_dich_vu
                    WHERE c.ma_goi_dich_vu = @selectedCombo;
                END
                ELSE
                BEGIN
                    INSERT @items
                    SELECT ma_dich_vu, @staffId, @start, DATEADD(MINUTE, minutes, @start)
                    FROM @services WHERE slot = @i % 6 + 1;

                    IF @i % 4 = 2
                        INSERT @items
                        SELECT s.ma_dich_vu, @staffId, i.scheduled_end, DATEADD(MINUTE, s.minutes, i.scheduled_end)
                        FROM @services s CROSS JOIN @items i WHERE s.slot = (@i + 1) % 6 + 1;
                END;

                EXEC dbo.BookServiceAppointment @customerId, @petId, @items, @selectedCombo, @appointmentId OUTPUT;
            END;

            DECLARE @created DATETIME2 = CASE WHEN @day > @today THEN DATEADD(HOUR, 8, CAST(@today AS DATETIME2))
                                             ELSE DATEADD(HOUR, -1, @start) END;
            UPDATE dbo.LichHen SET ngay_tao = @created WHERE ma_lich_hen = @appointmentId;

            IF @day < @today
            BEGIN
                IF @i % 5 = 0
                    EXEC dbo.SetAppointmentStatus @appointmentId, 'CANCELLED', N'Khách cần đổi kế hoạch.';
                ELSE IF @i % 5 = 1
                    EXEC dbo.SetAppointmentStatus @appointmentId, 'NO_SHOW';
                ELSE
                BEGIN
                    EXEC dbo.SetAppointmentStatus @appointmentId, 'CONFIRMED';
                    EXEC dbo.SetAppointmentStatus @appointmentId, 'CHECKED_IN';
                    IF @i % 4 = 0 WAITFOR DELAY '00:00:00.010';
                    EXEC dbo.SetAppointmentStatus @appointmentId, 'COMPLETED';

                    IF @i % 2 = 0
                    BEGIN
                        DECLARE @rating TINYINT = CASE WHEN @i % 4 = 0 THEN 5 ELSE 4 END;
                        DECLARE @comment NVARCHAR(1000) = CASE WHEN @rating = 5
                            THEN N'Nhân viên tư vấn rõ ràng, bé được chăm sóc rất tốt.'
                            ELSE N'Đặt lịch dễ, lần sau mình sẽ quay lại.' END;
                        EXEC dbo.SubmitReview @appointmentId, @customerId, @rating, @comment;
                    END;
                END;
            END
            ELSE IF @i % 2 = 0
                EXEC dbo.SetAppointmentStatus @appointmentId, 'CONFIRMED';

            -- Các ca lịch sử có thanh toán đủ, trả một phần, thất bại hoặc hoàn.
            -- Các ca sắp tới có thể chờ thu tiền mặt hoặc chờ giao dịch online.
            IF (@day < @today AND @i % 5 <> 4) OR (@day >= @today AND @i % 3 <> 0)
            BEGIN
                DECLARE @total DECIMAL(12,2) = (SELECT tong_tien FROM dbo.LichHen WHERE ma_lich_hen = @appointmentId);
                DECLARE @charge DECIMAL(12,2) = CASE WHEN @i % 5 = 3 THEN ROUND(@total / 2, 2) ELSE @total END;
                DECLARE @method VARCHAR(10) = CASE WHEN @i % 2 = 0 THEN 'CASH' ELSE 'ONLINE' END;
                DECLARE @reference NVARCHAR(100) = CASE WHEN @method = 'ONLINE' THEN CONCAT(N'DEMO-', @appointmentId) END;
                DECLARE @key UNIQUEIDENTIFIER = NEWID();
                DECLARE @paymentId INT;

                EXEC dbo.RecordPayment @appointmentId, @charge, @method, @key, @paymentId OUTPUT,
                    @transaction_ref = @reference;

                IF @day < @today
                BEGIN
                    IF @i % 5 = 1
                        EXEC dbo.SetPaymentStatus @paymentId, 'FAILED';
                    ELSE
                    BEGIN
                        -- Ghi thời điểm giả lập ngay khi chốt giao dịch để báo cáo có doanh thu theo ngày.
                        DECLARE @settledAt DATETIME2 = DATEADD(HOUR, 4, @start);
                        UPDATE dbo.ThanhToan SET trang_thai = 'PAID', thanh_toan_luc = @settledAt WHERE ma_thanh_toan = @paymentId;

                        IF @i % 5 = 0
                        BEGIN
                            DECLARE @refundId INT, @refundKey UNIQUEIDENTIFIER = NEWID();
                            DECLARE @refundReference NVARCHAR(100) = CASE WHEN @method = 'ONLINE'
                                THEN CONCAT(@reference, N'-REFUND') END;
                            EXEC dbo.RecordPayment @appointmentId, @charge, @method, @refundKey, @refundId OUTPUT,
                                @payment_type = 'REFUND', @original_payment_id = @paymentId, @transaction_ref = @refundReference;
                            UPDATE dbo.ThanhToan SET trang_thai = 'PAID', thanh_toan_luc = DATEADD(MINUTE, 20, @settledAt)
                            WHERE ma_thanh_toan = @refundId;
                        END;
                    END;
                END;
            END;

            IF @i % 2 = 0
                INSERT dbo.ThongBao (ma_tai_khoan, ma_lich_hen, loai, kenh, noi_dung, trang_thai, ngay_tao)
                VALUES (@customerId, @appointmentId, 'OTHER', 'PUSH',
                    N'Có cập nhật mới cho lịch hẹn PetCare của bạn.', 'SENT', @created);

            SET @i += 1;
        END;
    END;

    COMMIT;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK;
    THROW;
END CATCH;
GO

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
GO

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
