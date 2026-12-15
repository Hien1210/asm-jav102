/*
PetCare — Dữ liệu mẫu

Chạy sau petcare.sql trên SQL Server cục bộ. Các lịch và giao dịch mẫu chỉ được tạo một lần.

Tài khoản đăng nhập
- Quản trị viên: admin@petcare.vn / Admin@123
- Nhân viên: staff@petcare.vn / Staff@123
- Nhân viên phụ trách lịch mẫu: lich.demo@petcare.example / PetCareDemo2026!
- Khách hàng: khach.demo@petcare.example / PetCareDemo2026!
- Sáu khách hàng bổ sung: khach.demo1@petcare.example đến khach.demo6@petcare.example.
  Cả sáu dùng mật khẩu PetCareDemo2026!.

Dữ liệu trên database mới cài
- 10 tài khoản (1 quản trị viên, 2 nhân viên, 7 khách hàng) và 8 thú cưng.
- 6 dịch vụ, 3 combo, 5 phòng lưu trú, giờ mở cửa 7 ngày và 70 ca trực.
- 58 lịch/hóa đơn: 42 lịch dịch vụ (lẻ, nhiều dịch vụ, combo) và 16 lịch lưu trú.
- 52 giao dịch tiền mặt/online, gồm 8 khoản hoàn tiền. Có thanh toán đủ,
  thanh toán một phần, chờ thanh toán, thất bại và hóa đơn chưa có giao dịch.
- 13 đánh giá và 29 thông báo.
- Ngày lịch và giao dịch được tính theo ngày chạy script để thử lọc báo cáo.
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

    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE email = N'lich.demo@petcare.example')
    BEGIN
        DECLARE @today DATE = CAST(SYSDATETIME() AS DATE);
        DECLARE @demoHash NVARCHAR(255) = N'$2a$10$td49U4CWtR96ZKZiGXyg0.3Lty4ueztfMluYEZKhFX25fDqavOpZy';

        INSERT dbo.Users (full_name, email, password_hash, role)
        VALUES (N'Phạm Ngọc Linh (Demo)', N'lich.demo@petcare.example', @demoHash, 'STAFF');
        DECLARE @staffId INT = CONVERT(INT, SCOPE_IDENTITY());

        INSERT dbo.Rooms (room_code, room_type, daily_rate, status)
        VALUES (N'DEMO-01', N'Phòng lưu trú demo', 260000, 'AVAILABLE');
        DECLARE @roomId INT = CONVERT(INT, SCOPE_IDENTITY());

        DECLARE @profiles TABLE (
            slot INT PRIMARY KEY, full_name NVARCHAR(100), pet_name NVARCHAR(100),
            species NVARCHAR(50), breed NVARCHAR(100), weight_kg DECIMAL(5,2)
        );
        INSERT @profiles VALUES
            (1, N'Lê Thanh Mai', N'Mochi', N'Mèo', N'Anh lông ngắn', 4.60),
            (2, N'Trần Gia Huy', N'Ken', N'Chó', N'Corgi', 10.30),
            (3, N'Võ Thu Hà', N'Mây', N'Mèo', N'Mèo ta', 3.40),
            (4, N'Đặng Nhật Nam', N'Bắp', N'Chó', N'Poodle', 5.80),
            (5, N'Phan Bảo Ngọc', N'Nâu', N'Chó', N'Pomeranian', 3.90),
            (6, N'Ngô Minh Khang', N'Tôm', N'Mèo', N'Mèo Xiêm', 4.20);

        INSERT dbo.Users (full_name, email, password_hash, role, created_at)
        SELECT full_name, CONCAT(N'khach.demo', slot, N'@petcare.example'),
               @demoHash, 'CUSTOMER', DATEADD(DAY, -45 + slot, @today)
        FROM @profiles;

        DECLARE @customers TABLE (slot INT PRIMARY KEY, customer_id INT, pet_id INT);
        INSERT dbo.Pets (owner_id, name, species, breed, weight_kg, birth_date)
        SELECT u.user_id, p.pet_name, p.species, p.breed, p.weight_kg, '20240301'
        FROM @profiles p
        JOIN dbo.Users u ON u.email = CONCAT(N'khach.demo', p.slot, N'@petcare.example');

        INSERT @customers
        SELECT p.slot, u.user_id, pet.pet_id
        FROM @profiles p
        JOIN dbo.Users u ON u.email = CONCAT(N'khach.demo', p.slot, N'@petcare.example')
        JOIN dbo.Pets pet ON pet.owner_id = u.user_id AND pet.name = p.pet_name;

        INSERT @customers
        SELECT TOP (1) 0, u.user_id, p.pet_id
        FROM dbo.Users u
        JOIN dbo.Pets p ON p.owner_id = u.user_id
        WHERE u.email = N'khach.demo@petcare.example' AND p.name = N'Bông'
        ORDER BY p.pet_id;

        IF (SELECT COUNT(*) FROM @customers) <> 7
            THROW 51201, 'PetCare demo customer and pet profiles are incomplete.', 1;

        DECLARE @comboId INT = (SELECT MIN(combo_id) FROM dbo.Combos
            WHERE name = N'Combo Tắm Sấy & Vệ Sinh Toàn Diện' AND is_active = 1);
        DECLARE @services TABLE (slot INT PRIMARY KEY, service_id INT, minutes INT);
        INSERT @services
        SELECT ROW_NUMBER() OVER (ORDER BY service_id), service_id, duration_minutes
        FROM dbo.Services
        WHERE is_active = 1 AND name IN (N'Grooming & Tắm sấy', N'Cắt tỉa tạo kiểu chuẩn Salon',
            N'Spa thảo dược & Chăm sóc da', N'Vệ sinh tai & cắt mài móng',
            N'Khám sức khỏe tổng quát', N'Tiêm phòng vaccine định kỳ');

        IF @comboId IS NULL OR (SELECT COUNT(*) FROM @services) <> 6
            THROW 51202, 'PetCare demo needs its six active services and grooming combo.', 1;

        INSERT dbo.StaffSkills (staff_id, service_id)
        SELECT @staffId, service_id FROM dbo.Services WHERE is_active = 1 AND category <> 'BOARDING';

        DECLARE @items dbo.ServiceBookingItems;
        DECLARE @i INT = 0;
        WHILE @i < 56
        BEGIN
            DECLARE @day DATE = DATEADD(DAY, @i - 40, @today);
            DECLARE @start DATETIME2 = DATEADD(HOUR, 9, CAST(@day AS DATETIME2));
            DECLARE @checkout DATE = DATEADD(DAY, 1, @day);
            DECLARE @customerId INT, @petId INT, @appointmentId INT;
            SELECT @customerId = customer_id, @petId = pet_id FROM @customers WHERE slot = @i % 7;

            INSERT dbo.Shifts (staff_id, work_date, start_time, end_time)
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
                    SELECT c.service_id, @staffId,
                        DATEADD(MINUTE, CAST(SUM(s.duration_minutes) OVER (ORDER BY c.service_id) AS INT) - s.duration_minutes, @start),
                        DATEADD(MINUTE, CAST(SUM(s.duration_minutes) OVER (ORDER BY c.service_id) AS INT), @start)
                    FROM dbo.ComboServices c
                    JOIN dbo.Services s ON s.service_id = c.service_id
                    WHERE c.combo_id = @selectedCombo;
                END
                ELSE
                BEGIN
                    INSERT @items
                    SELECT service_id, @staffId, @start, DATEADD(MINUTE, minutes, @start)
                    FROM @services WHERE slot = @i % 6 + 1;

                    IF @i % 4 = 2
                        INSERT @items
                        SELECT s.service_id, @staffId, i.scheduled_end, DATEADD(MINUTE, s.minutes, i.scheduled_end)
                        FROM @services s CROSS JOIN @items i WHERE s.slot = (@i + 1) % 6 + 1;
                END;

                EXEC dbo.BookServiceAppointment @customerId, @petId, @items, @selectedCombo, @appointmentId OUTPUT;
            END;

            DECLARE @created DATETIME2 = CASE WHEN @day > @today THEN DATEADD(HOUR, 8, CAST(@today AS DATETIME2))
                                             ELSE DATEADD(HOUR, -1, @start) END;
            UPDATE dbo.Appointments SET created_at = @created WHERE appointment_id = @appointmentId;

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
                DECLARE @total DECIMAL(12,2) = (SELECT total_amount FROM dbo.Appointments WHERE appointment_id = @appointmentId);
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
                        UPDATE dbo.Payments SET status = 'PAID', paid_at = @settledAt WHERE payment_id = @paymentId;

                        IF @i % 5 = 0
                        BEGIN
                            DECLARE @refundId INT, @refundKey UNIQUEIDENTIFIER = NEWID();
                            DECLARE @refundReference NVARCHAR(100) = CASE WHEN @method = 'ONLINE'
                                THEN CONCAT(@reference, N'-REFUND') END;
                            EXEC dbo.RecordPayment @appointmentId, @charge, @method, @refundKey, @refundId OUTPUT,
                                @payment_type = 'REFUND', @original_payment_id = @paymentId, @transaction_ref = @refundReference;
                            UPDATE dbo.Payments SET status = 'PAID', paid_at = DATEADD(MINUTE, 20, @settledAt)
                            WHERE payment_id = @refundId;
                        END;
                    END;
                END;
            END;

            IF @i % 2 = 0
                INSERT dbo.Notifications (user_id, appointment_id, type, channel, content, status, created_at)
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
