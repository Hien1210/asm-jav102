/*
PetCare — Dữ liệu mẫu

Chạy sau petcare.sql trên SQL Server cục bộ. Có thể nạp lại dữ liệu demo.

Tài khoản đăng nhập
- Quản trị viên: admin@petcare.vn / Admin@123
- Nhân viên: staff@petcare.vn / Staff@123
- Khách hàng: khach.demo@petcare.example / PetCareDemo2026!

Dữ liệu trên database mới cài
- 2 thú cưng: Bông (chó Poodle) và Míu (mèo ta).
- 6 dịch vụ: tắm sấy, cắt tỉa, spa, vệ sinh tai và móng, khám sức khỏe, tiêm phòng.
- 3 combo và 4 phòng lưu trú: 2 phòng Tiêu chuẩn, 1 Deluxe, 1 VIP.
- Giờ mở cửa 7 ngày trong tuần và ca trực nhân viên trong 14 ngày.
- Bông đã lưu trú xong, thanh toán tiền mặt 400.000 đồng và được đánh giá 5 sao.
- Míu có lịch phòng VIP chờ xác nhận và 1 thông báo trong ứng dụng.
*/

USE [PetCare];

GO

-- 5. Tạo sẵn tài khoản ADMIN và STAFF mẫu (mật khẩu đã mã hóa BCrypt)
--    - Admin: admin@petcare.vn / 0900000001 | Mật khẩu: Admin@123
--    - Staff: staff@petcare.vn / 0900000002 | Mật khẩu: Staff@123
IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE email = N'admin@petcare.vn')
BEGIN
    INSERT INTO dbo.Users (full_name, email, phone, password_hash, role, is_active)
    VALUES (
        N'Quản Trị Viên PetCare',
        N'admin@petcare.vn',
        N'0900000001',
        N'$2a$12$qLe67BZDZTzjw6fvEVfAcOs.05XjpDI2u1iT25JWLQQuZrBLZE2Yi',
        'ADMIN',
        1
    );
END;

IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE email = N'staff@petcare.vn')
BEGIN
    INSERT INTO dbo.Users (full_name, email, phone, password_hash, role, is_active)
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
IF NOT EXISTS (SELECT 1 FROM dbo.BusinessHours)
BEGIN
    INSERT INTO dbo.BusinessHours(day_of_week, open_time, close_time, is_closed) VALUES
    (0,'08:00','20:30',0),
    (1,'08:00','20:30',0),
    (2,'08:00','20:30',0),
    (3,'08:00','20:30',0),
    (4,'08:00','20:30',0),
    (5,'08:00','20:30',0),
    (6,'08:00','20:30',0);
END;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.Services WHERE name = N'Grooming & Tắm sấy')
    INSERT INTO dbo.Services(name, description, category, duration_minutes, price, is_active)
    VALUES (N'Grooming & Tắm sấy', N'Làm sạch sâu với sữa tắm thảo mộc hữu cơ, sấy phồng và xịt dưỡng tinh dầu.', 'GROOMING', 45, 150000, 1);

IF NOT EXISTS (SELECT 1 FROM dbo.Services WHERE name = N'Cắt tỉa tạo kiểu chuẩn Salon')
    INSERT INTO dbo.Services(name, description, category, duration_minutes, price, is_active)
    VALUES (N'Cắt tỉa tạo kiểu chuẩn Salon', N'Tạo form dáng theo yêu cầu (Teddy Bear, Bichon, Corgi...) bởi Master Groomer.', 'GROOMING', 90, 280000, 1);

IF NOT EXISTS (SELECT 1 FROM dbo.Services WHERE name = N'Spa thảo dược & Chăm sóc da')
    INSERT INTO dbo.Services(name, description, category, duration_minutes, price, is_active)
    VALUES (N'Spa thảo dược & Chăm sóc da', N'Ủ bùn khoáng và tinh chất Collagen giúp dịu da nhạy cảm, phục hồi lông mượt.', 'GROOMING', 60, 350000, 1);

IF NOT EXISTS (SELECT 1 FROM dbo.Services WHERE name = N'Vệ sinh tai & cắt mài móng')
    INSERT INTO dbo.Services(name, description, category, duration_minutes, price, is_active)
    VALUES (N'Vệ sinh tai & cắt mài móng', N'Nhổ lông tai êm ái, làm sạch ống tai thảo dược, cắt mài nhẵn móng và vệ sinh bàn chân.', 'GROOMING', 30, 120000, 1);

IF NOT EXISTS (SELECT 1 FROM dbo.Services WHERE name = N'Khám sức khỏe tổng quát')
    INSERT INTO dbo.Services(name, description, category, duration_minutes, price, is_active)
    VALUES (N'Khám sức khỏe tổng quát', N'Tầm soát da lông, tai, răng miệng, cân nặng và tư vấn chế độ dinh dưỡng cho bé.', 'MEDICAL', 30, 180000, 1);

IF NOT EXISTS (SELECT 1 FROM dbo.Services WHERE name = N'Tiêm phòng vaccine định kỳ')
    INSERT INTO dbo.Services(name, description, category, duration_minutes, price, is_active)
    VALUES (N'Tiêm phòng vaccine định kỳ', N'Tiêm vaccine phòng bệnh tiêu chuẩn theo phác đồ thú y và theo dõi sau tiêm.', 'VACCINATION', 30, 250000, 1);
GO

-- Seed Combos + ComboServices
DECLARE @svcBath INT = (SELECT TOP 1 service_id FROM dbo.Services WHERE name = N'Grooming & Tắm sấy');
DECLARE @svcCut INT = (SELECT TOP 1 service_id FROM dbo.Services WHERE name = N'Cắt tỉa tạo kiểu chuẩn Salon');
DECLARE @svcHygiene INT = (SELECT TOP 1 service_id FROM dbo.Services WHERE name = N'Vệ sinh tai & cắt mài móng');
DECLARE @svcExam INT = (SELECT TOP 1 service_id FROM dbo.Services WHERE name = N'Khám sức khỏe tổng quát');
DECLARE @svcVac INT = (SELECT TOP 1 service_id FROM dbo.Services WHERE name = N'Tiêm phòng vaccine định kỳ');

IF @svcBath IS NOT NULL AND @svcHygiene IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM dbo.Combos WHERE name = N'Combo Tắm Sấy & Vệ Sinh Toàn Diện')
BEGIN
    INSERT INTO dbo.Combos(name, description, price, is_active)
    VALUES (N'Combo Tắm Sấy & Vệ Sinh Toàn Diện', N'Gồm Grooming & Tắm sấy thảo mộc kết hợp Vệ sinh tai & cắt mài móng tiết kiệm 50.000đ.', 220000, 1);
    DECLARE @c1 INT = CONVERT(INT, SCOPE_IDENTITY());
    INSERT INTO dbo.ComboServices(combo_id, service_id) VALUES (@c1, @svcBath), (@c1, @svcHygiene);
END;

IF @svcBath IS NOT NULL AND @svcCut IS NOT NULL AND @svcHygiene IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM dbo.Combos WHERE name = N'Combo Spa & Cắt Tỉa Chuẩn Salon')
BEGIN
    INSERT INTO dbo.Combos(name, description, price, is_active)
    VALUES (N'Combo Spa & Cắt Tỉa Chuẩn Salon', N'Trọn gói Tắm sấy thảo mộc, Cắt tỉa tạo kiểu và Vệ sinh tai móng ưu đãi.', 490000, 1);
    DECLARE @c2 INT = CONVERT(INT, SCOPE_IDENTITY());
    INSERT INTO dbo.ComboServices(combo_id, service_id) VALUES (@c2, @svcBath), (@c2, @svcCut), (@c2, @svcHygiene);
END;

IF @svcExam IS NOT NULL AND @svcVac IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM dbo.Combos WHERE name = N'Combo Khám & Tiêm Phòng Định Kỳ')
BEGIN
    INSERT INTO dbo.Combos(name, description, price, is_active)
    VALUES (N'Combo Khám & Tiêm Phòng Định Kỳ', N'Kiểm tra sức khỏe tổng quát kết hợp tiêm phòng vaccine định kỳ an toàn.', 380000, 1);
    DECLARE @c3 INT = CONVERT(INT, SCOPE_IDENTITY());
    INSERT INTO dbo.ComboServices(combo_id, service_id) VALUES (@c3, @svcExam), (@c3, @svcVac);
END;
GO

-- Seed Boarding Rooms
IF NOT EXISTS (SELECT 1 FROM dbo.Rooms WHERE room_code = N'STD-01')
    INSERT INTO dbo.Rooms(room_code, room_type, daily_rate, status) VALUES (N'STD-01', N'Phòng Tiêu chuẩn (Chó/Mèo < 8kg)', 200000, 'AVAILABLE');
IF NOT EXISTS (SELECT 1 FROM dbo.Rooms WHERE room_code = N'STD-02')
    INSERT INTO dbo.Rooms(room_code, room_type, daily_rate, status) VALUES (N'STD-02', N'Phòng Tiêu chuẩn (Chó/Mèo < 8kg)', 200000, 'AVAILABLE');
IF NOT EXISTS (SELECT 1 FROM dbo.Rooms WHERE room_code = N'DLX-01')
    INSERT INTO dbo.Rooms(room_code, room_type, daily_rate, status) VALUES (N'DLX-01', N'Phòng Deluxe (Chó cỡ trung 8-20kg)', 320000, 'AVAILABLE');
IF NOT EXISTS (SELECT 1 FROM dbo.Rooms WHERE room_code = N'VIP-01')
    INSERT INTO dbo.Rooms(room_code, room_type, daily_rate, status) VALUES (N'VIP-01', N'Phòng VIP Camera 24/7 (Mọi kích cỡ)', 480000, 'AVAILABLE');
GO

-- Ensure active STAFF members have skills for all active non-boarding services and shifts for the next 14 days
DECLARE @staffId INT;
DECLARE staff_cursor CURSOR LOCAL FAST_FORWARD FOR
    SELECT user_id FROM dbo.Users WHERE role = 'STAFF' AND is_active = 1;

OPEN staff_cursor;
FETCH NEXT FROM staff_cursor INTO @staffId;
WHILE @@FETCH_STATUS = 0
BEGIN
    INSERT INTO dbo.StaffSkills(staff_id, service_id)
    SELECT @staffId, s.service_id
    FROM dbo.Services s
    WHERE s.is_active = 1 AND s.category <> 'BOARDING'
      AND NOT EXISTS (SELECT 1 FROM dbo.StaffSkills sk WHERE sk.staff_id = @staffId AND sk.service_id = s.service_id);

    DECLARE @d INT = 0;
    WHILE @d < 14
    BEGIN
        DECLARE @workDate DATE = DATEADD(DAY, @d, CAST(SYSDATETIME() AS DATE));
        IF NOT EXISTS (SELECT 1 FROM dbo.Shifts WHERE staff_id = @staffId AND work_date = @workDate)
        BEGIN
            INSERT INTO dbo.Shifts(staff_id, work_date, start_time, end_time)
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
    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE email = @email)
    BEGIN
        INSERT dbo.Users (full_name, email, password_hash, role)
        VALUES (N'Nguyễn Minh An (Demo)', @email,
            N'$2a$10$td49U4CWtR96ZKZiGXyg0.3Lty4ueztfMluYEZKhFX25fDqavOpZy', 'CUSTOMER');

        DECLARE @customerId INT = CONVERT(INT, SCOPE_IDENTITY());
        INSERT dbo.Pets (owner_id, name, species, breed, weight_kg, birth_date)
        VALUES (@customerId, N'Bông', N'Chó', N'Poodle', 5.20, '20230310');

        DECLARE @dogId INT = CONVERT(INT, SCOPE_IDENTITY());
        INSERT dbo.Pets (owner_id, name, species, breed, weight_kg, birth_date)
        VALUES (@customerId, N'Míu', N'Mèo', N'Mèo ta', 3.80, '20240915');

        DECLARE @catId INT = CONVERT(INT, SCOPE_IDENTITY());
        DECLARE @roomId INT = (SELECT room_id FROM dbo.Rooms WHERE room_code = N'STD-01');
        DECLARE @vipRoomId INT = (SELECT room_id FROM dbo.Rooms WHERE room_code = N'VIP-01');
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

        DECLARE @amount DECIMAL(12,2) = (SELECT subtotal_amount FROM dbo.Appointments WHERE appointment_id = @completedId);
        EXEC dbo.RecordPayment @completedId, @amount, 'CASH', @paymentKey, @paymentId OUTPUT;
        EXEC dbo.SetPaymentStatus @paymentId, 'PAID';
        EXEC dbo.SubmitReview @completedId, @customerId, 5, N'Phòng sạch, nhân viên chăm sóc Bông rất chu đáo.';

        EXEC dbo.BookBoardingAppointment @customerId, @catId, @vipRoomId, @futureIn, @futureOut, @pendingId OUTPUT;
        INSERT dbo.Notifications (user_id, appointment_id, type, channel, content, status)
        VALUES (@customerId, @pendingId, 'OTHER', 'PUSH', N'PetCare đã nhận yêu cầu đặt phòng cho Míu.', 'SENT');
    END;

    COMMIT;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK;
    THROW;
END CATCH;
