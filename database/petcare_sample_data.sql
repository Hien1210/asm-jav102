-- Dữ liệu demo cho PetCare cục bộ. Chạy sau khi cài schema và các migration.
USE [PetCare];
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.AcquirePetCareLock;

    INSERT dbo.Services (name, description, category, duration_minutes, price)
    SELECT v.name, v.description, v.category, v.duration_minutes, v.price
    FROM (VALUES
        (N'Grooming & Tắm sấy', N'Tắm, sấy khô và chải lông.', 'GROOMING', 45, 150000),
        (N'Vệ sinh tai & cắt mài móng', N'Vệ sinh tai và chăm sóc móng.', 'GROOMING', 30, 120000),
        (N'Khám sức khỏe tổng quát', N'Kiểm tra thể trạng và tư vấn chăm sóc.', 'MEDICAL', 30, 180000)
    ) v(name, description, category, duration_minutes, price)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.Services s WHERE s.name = v.name);

    IF NOT EXISTS (SELECT 1 FROM dbo.Combos WHERE name = N'Combo Tắm Sấy & Vệ Sinh Toàn Diện')
    BEGIN
        INSERT dbo.Combos (name, description, price)
        VALUES (N'Combo Tắm Sấy & Vệ Sinh Toàn Diện', N'Tắm sấy, vệ sinh tai và cắt mài móng.', 220000);

        DECLARE @comboId INT = CONVERT(INT, SCOPE_IDENTITY());
        INSERT dbo.ComboServices (combo_id, service_id)
        SELECT @comboId, MIN(service_id)
        FROM dbo.Services
        WHERE name IN (N'Grooming & Tắm sấy', N'Vệ sinh tai & cắt mài móng')
        GROUP BY name;
    END;

    INSERT dbo.Rooms (room_code, room_type, daily_rate, status)
    SELECT v.room_code, v.room_type, v.daily_rate, 'AVAILABLE'
    FROM (VALUES
        (N'STD-01', N'Phòng Tiêu chuẩn (Chó/Mèo < 8kg)', 200000),
        (N'DLX-01', N'Phòng Deluxe (Chó cỡ trung 8-20kg)', 320000),
        (N'VIP-01', N'Phòng VIP Camera 24/7 (Mọi kích cỡ)', 480000)
    ) v(room_code, room_type, daily_rate)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.Rooms r WHERE r.room_code = v.room_code);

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
