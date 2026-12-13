-- PetCare 14 bảng. Cài trên database trống bằng sqlcmd -b -f 65001.

USE master;
GO
IF DB_ID(N'PetCare') IS NULL
    EXEC(N'CREATE DATABASE [PetCare]');
GO
USE [PetCare];
GO

-- PetCare corrected schema v2 (SQL Server 2016 SP1+).
-- FRESH EMPTY DATABASE ONLY. Not an ALTER/migration script; never drops data.
-- Run with sqlcmd -b (stop on error), or a runner that stops/rolls back on any batch error.
-- Dates/times are local business time consistently. No overnight service/shift.
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;
IF EXISTS (SELECT 1 FROM sys.tables WHERE is_ms_shipped = 0)
    THROW 51000, 'Install only into an empty database.', 1;
BEGIN TRANSACTION;
GO
-- =========================================================
-- PetCare Smart Appointment - Database Schema
-- DBMS: SQL Server (T-SQL)
-- =========================================================

-- ============== 1. USERS & ROLES ==============
CREATE TABLE dbo.Users (
    user_id         INT IDENTITY(1,1) PRIMARY KEY,
    full_name       NVARCHAR(100)   NOT NULL,
    email           NVARCHAR(100)   NOT NULL UNIQUE,
    phone           NVARCHAR(20),
    password_hash   NVARCHAR(255)   NOT NULL,
    role            VARCHAR(20)     NOT NULL
                    CHECK (role IN ('CUSTOMER','STAFF','ADMIN')),
    is_active       BIT             NOT NULL DEFAULT 1,
    created_at      DATETIME2       NOT NULL DEFAULT SYSDATETIME()
);

-- ============== 2. PETS ==============
CREATE TABLE dbo.Pets (
    pet_id          INT IDENTITY(1,1) PRIMARY KEY,
    owner_id        INT             NOT NULL REFERENCES dbo.Users(user_id),
    name            NVARCHAR(100)   NOT NULL,
    species         NVARCHAR(50)    NOT NULL,   -- chó, mèo, ...
    breed           NVARCHAR(100),
    weight_kg       DECIMAL(5,2) CHECK (weight_kg > 0),
    birth_date      DATE,
    medical_notes   NVARCHAR(MAX),              -- lịch sử khám tóm tắt
    created_at      DATETIME2       NOT NULL DEFAULT SYSDATETIME()
);

-- ============== 3. SERVICES ==============
CREATE TABLE dbo.Services (
    service_id      INT IDENTITY(1,1) PRIMARY KEY,
    name            NVARCHAR(100)   NOT NULL,
    description     NVARCHAR(500),
    category        VARCHAR(20)     NOT NULL
                    CHECK (category IN ('GROOMING','MEDICAL','VACCINATION','BOARDING','OTHER')),
    duration_minutes INT            NOT NULL DEFAULT 30 CHECK (duration_minutes > 0),  -- không dùng cho BOARDING
    price           DECIMAL(10,2)   NOT NULL CHECK (price >= 0),
    is_active       BIT             NOT NULL DEFAULT 1
);

-- ============== 4. COMBOS (gói nhiều dịch vụ) ==============
CREATE TABLE dbo.Combos (
    combo_id        INT IDENTITY(1,1) PRIMARY KEY,
    name            NVARCHAR(100)   NOT NULL,
    description     NVARCHAR(500),
    price           DECIMAL(10,2)   NOT NULL CHECK (price >= 0),   -- giá gói (thường rẻ hơn tổng lẻ)
    is_active       BIT             NOT NULL DEFAULT 1
);

CREATE TABLE dbo.ComboServices (
    combo_id        INT             NOT NULL REFERENCES dbo.Combos(combo_id),
    service_id      INT             NOT NULL REFERENCES dbo.Services(service_id),
    PRIMARY KEY (combo_id, service_id)
);

-- ============== 5. STAFF SKILLS (many-to-many) ==============
CREATE TABLE dbo.StaffSkills (
    staff_id        INT             NOT NULL REFERENCES dbo.Users(user_id),
    service_id      INT             NOT NULL REFERENCES dbo.Services(service_id),
    PRIMARY KEY (staff_id, service_id)
);

-- ============== 6. SHIFTS (ca làm việc) ==============
CREATE TABLE dbo.Shifts (
    shift_id        INT IDENTITY(1,1) PRIMARY KEY,
    staff_id        INT             NOT NULL REFERENCES dbo.Users(user_id),
    work_date       DATE            NOT NULL,
    start_time      TIME            NOT NULL,
    end_time        TIME            NOT NULL,
    CONSTRAINT CK_Shift_Time CHECK (start_time < end_time)
);

-- ============== 7. BUSINESS HOURS ==============
CREATE TABLE dbo.BusinessHours (
    day_of_week     TINYINT         PRIMARY KEY CHECK (day_of_week BETWEEN 0 AND 6),  -- 0=CN ... 6=Thứ 7
    open_time       TIME,
    close_time      TIME,
    is_closed       BIT             NOT NULL DEFAULT 0,
    CONSTRAINT CK_BusinessHours_Time CHECK (
        (is_closed = 1 AND open_time IS NULL AND close_time IS NULL) OR
        (is_closed = 0 AND open_time IS NOT NULL AND close_time IS NOT NULL AND open_time < close_time))
);

-- ============== 8. ROOMS (cho boarding) ==============
CREATE TABLE dbo.Rooms (
    room_id         INT IDENTITY(1,1) PRIMARY KEY,
    room_code       NVARCHAR(20)    NOT NULL UNIQUE,
    room_type       NVARCHAR(50),               -- size/loài phù hợp
    daily_rate      DECIMAL(10,2)   NOT NULL CHECK (daily_rate >= 0),
    status          VARCHAR(20)     NOT NULL DEFAULT 'AVAILABLE'
                    CHECK (status IN ('AVAILABLE','OCCUPIED','MAINTENANCE'))
);

-- ============== 9. APPOINTMENTS (bảng gốc) ==============
CREATE TABLE dbo.Appointments (
    appointment_id  INT IDENTITY(1,1) PRIMARY KEY,
    customer_id     INT             NOT NULL REFERENCES dbo.Users(user_id),
    pet_id          INT             NOT NULL REFERENCES dbo.Pets(pet_id),
    appointment_type VARCHAR(10)    NOT NULL
                    CHECK (appointment_type IN ('SERVICE','BOARDING')),
    combo_id        INT             NULL REFERENCES dbo.Combos(combo_id),  -- NULL nếu đặt lẻ, không qua combo
    status          VARCHAR(20)     NOT NULL DEFAULT 'DRAFT'
                    CHECK (status IN ('DRAFT','PENDING','CONFIRMED','CHECKED_IN',
                                       'IN_PROGRESS','COMPLETED','CANCELLED','NO_SHOW')),
    cancel_reason   NVARCHAR(255),
    created_at      DATETIME2       NOT NULL DEFAULT SYSDATETIME(),
    updated_at      DATETIME2       NOT NULL DEFAULT SYSDATETIME(),
    subtotal_amount DECIMAL(12,2) NOT NULL DEFAULT 0 CHECK (subtotal_amount >= 0),
    combo_price_at_booking DECIMAL(10,2) NULL CHECK (combo_price_at_booking >= 0),
    adjustment_amount DECIMAL(12,2) NOT NULL DEFAULT 0 CHECK (adjustment_amount >= 0),
    total_amount AS CONVERT(DECIMAL(12,2), subtotal_amount + adjustment_amount) PERSISTED,
    CONSTRAINT CK_Appointments_Combo CHECK (
       (combo_id IS NULL AND combo_price_at_booking IS NULL) OR
       (combo_id IS NOT NULL AND combo_price_at_booking IS NOT NULL AND appointment_type = 'SERVICE')),
    CONSTRAINT CK_Appointments_CancelReason CHECK (
       status <> 'CANCELLED' OR (cancel_reason IS NOT NULL AND LEN(LTRIM(RTRIM(cancel_reason))) > 0)),
    CONSTRAINT UQ_Appointments_Customer UNIQUE (appointment_id, customer_id)
);

-- ============== 10. APPOINTMENT SERVICES (1 lịch hẹn - nhiều dịch vụ) ==============
-- Mỗi dòng = 1 dịch vụ trong lịch hẹn, có thể khác nhân viên/khung giờ nhau.
CREATE TABLE dbo.AppointmentServices (
    appointment_id  INT             NOT NULL REFERENCES dbo.Appointments(appointment_id),
    service_id      INT             NOT NULL REFERENCES dbo.Services(service_id),
    staff_id        INT             NOT NULL REFERENCES dbo.Users(user_id),
    scheduled_start DATETIME2       NOT NULL,
    scheduled_end   DATETIME2       NOT NULL,
    price_at_booking DECIMAL(10,2)  NOT NULL CHECK (price_at_booking >= 0),   -- giá tại thời điểm đặt (phòng khi giá dịch vụ đổi sau này)
    line_status     VARCHAR(20)     NOT NULL DEFAULT 'PENDING'
                    CHECK (line_status IN ('PENDING','IN_PROGRESS','COMPLETED','CANCELLED')),
    PRIMARY KEY (appointment_id, service_id),
    CONSTRAINT CK_AppointmentServices_Time CHECK (scheduled_start < scheduled_end),
    CONSTRAINT FK_AppointmentServices_Skill FOREIGN KEY (staff_id, service_id)
        REFERENCES dbo.StaffSkills(staff_id, service_id)
);

-- ============== 11. BOARDING DETAILS (1-1, khi type=BOARDING) ==============
CREATE TABLE dbo.BoardingDetails (
    appointment_id  INT             PRIMARY KEY REFERENCES dbo.Appointments(appointment_id),
    room_id         INT             NOT NULL REFERENCES dbo.Rooms(room_id),
    check_in_date   DATE            NOT NULL,
    check_out_date  DATE            NOT NULL,
    daily_rate_at_booking DECIMAL(10,2) NOT NULL CHECK (daily_rate_at_booking >= 0),
    actual_check_in DATETIME2,
    actual_check_out DATETIME2,
    CONSTRAINT CK_Boarding_Actual CHECK (actual_check_out IS NULL OR
        (actual_check_in IS NOT NULL AND actual_check_in < actual_check_out)),
    CONSTRAINT CK_Boarding_Date CHECK (check_in_date < check_out_date)
);

-- ============== 12. PAYMENTS ==============
-- Multiple immutable charge/refund attempts per appointment; settlement limits enforced below.
CREATE TABLE dbo.Payments (
    payment_id      INT IDENTITY(1,1) PRIMARY KEY,
    appointment_id  INT             NOT NULL REFERENCES dbo.Appointments(appointment_id),
    amount          DECIMAL(12,2)   NOT NULL CHECK (amount > 0),
    method          VARCHAR(10)     NOT NULL CHECK (method IN ('CASH','ONLINE')),
    status          VARCHAR(10)     NOT NULL DEFAULT 'PENDING'
                    CHECK (status IN ('PENDING','PAID','FAILED')),
    transaction_ref NVARCHAR(100),              -- mã giao dịch cổng thanh toán
    paid_at         DATETIME2,
    payment_key UNIQUEIDENTIFIER NOT NULL DEFAULT NEWID() UNIQUE,
    payment_type VARCHAR(6) NOT NULL DEFAULT 'CHARGE' CHECK (payment_type IN ('CHARGE','REFUND')),
    original_payment_id INT NULL REFERENCES dbo.Payments(payment_id),
    CONSTRAINT CK_Payments_Refund CHECK (
        (payment_type = 'CHARGE' AND original_payment_id IS NULL) OR
        (payment_type = 'REFUND' AND original_payment_id IS NOT NULL)),
    CONSTRAINT CK_Payments_PaidAt CHECK (
        (status = 'PAID' AND paid_at IS NOT NULL) OR (status <> 'PAID' AND paid_at IS NULL)),
    CONSTRAINT CK_Payments_OnlineRef CHECK (
        method <> 'ONLINE' OR (transaction_ref IS NOT NULL AND LEN(LTRIM(RTRIM(transaction_ref))) > 0))
);

-- ============== 13. REVIEWS ==============
CREATE TABLE dbo.Reviews (
    review_id       INT IDENTITY(1,1) PRIMARY KEY,
    appointment_id  INT             NOT NULL REFERENCES dbo.Appointments(appointment_id) UNIQUE,
    customer_id     INT             NOT NULL REFERENCES dbo.Users(user_id),
    CONSTRAINT FK_Reviews_AppointmentCustomer FOREIGN KEY (appointment_id, customer_id)
        REFERENCES dbo.Appointments(appointment_id, customer_id),
    rating          TINYINT         NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment         NVARCHAR(1000),
    created_at      DATETIME2       NOT NULL DEFAULT SYSDATETIME()
);

-- ============== 14. NOTIFICATIONS ==============
CREATE TABLE dbo.Notifications (
    notification_id INT IDENTITY(1,1) PRIMARY KEY,
    user_id         INT             NOT NULL REFERENCES dbo.Users(user_id),
    appointment_id  INT             NULL REFERENCES dbo.Appointments(appointment_id),
    type            VARCHAR(20)     NOT NULL
                    CHECK (type IN ('REMINDER','CONFIRMATION','CANCELLATION','OTHER')),
    channel         VARCHAR(10)     NOT NULL CHECK (channel IN ('EMAIL','SMS','PUSH')),
    content         NVARCHAR(500),
    status          VARCHAR(10)     NOT NULL DEFAULT 'PENDING'
                    CHECK (status IN ('PENDING','SENT','FAILED')),
    created_at      DATETIME2       NOT NULL DEFAULT SYSDATETIME()
);

-- ============== INDEXES GỢI Ý ==============
CREATE INDEX IX_Pets_Owner ON dbo.Pets(owner_id);
CREATE INDEX IX_Appointments_Customer ON dbo.Appointments(customer_id);
CREATE INDEX IX_Appointments_Status ON dbo.Appointments(status);
CREATE INDEX IX_ApptServices_Staff_Time ON dbo.AppointmentServices(staff_id, scheduled_start);
CREATE INDEX IX_ApptServices_Appointment ON dbo.AppointmentServices(appointment_id);
CREATE INDEX IX_Shifts_Staff_Date ON dbo.Shifts(staff_id, work_date);
CREATE INDEX IX_Boarding_Room_Date ON dbo.BoardingDetails(room_id, check_in_date, check_out_date);

ALTER TABLE dbo.Pets ADD CONSTRAINT UQ_Pets_Owner UNIQUE(pet_id, owner_id);
ALTER TABLE dbo.Appointments ADD CONSTRAINT FK_Appointments_PetOwner
    FOREIGN KEY(pet_id, customer_id) REFERENCES dbo.Pets(pet_id, owner_id);
CREATE UNIQUE INDEX UX_Payments_TransactionRef ON dbo.Payments(transaction_ref) WHERE transaction_ref IS NOT NULL;
CREATE INDEX IX_Payments_Appointment ON dbo.Payments(appointment_id, payment_type, status);
CREATE INDEX IX_Appointments_Pet ON dbo.Appointments(pet_id, status);
GO
CREATE TYPE dbo.ServiceBookingItems AS TABLE (
    service_id INT NOT NULL PRIMARY KEY,
    staff_id INT NOT NULL,
    scheduled_start DATETIME2 NOT NULL,
    scheduled_end DATETIME2 NOT NULL,
    CHECK (scheduled_start < scheduled_end)
);
GO
CREATE PROCEDURE dbo.AcquirePetCareLock
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @result INT;
    EXEC @result = sys.sp_getapplock @Resource = N'PetCare:integrity:v2',
        @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 10000;
    IF @result < 0 THROW 51001, 'Booking is busy. Retry the entire transaction.', 1;
END;
GO
-- One shared validator also runs after master-data edits, not only child inserts.
-- Coarse locking is intentional for a small deployment; no external calls in these transactions.
CREATE PROCEDURE dbo.AssertPetCareIntegrity
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
    EXEC dbo.AcquirePetCareLock;

    IF EXISTS (SELECT 1 FROM dbo.Pets p JOIN dbo.Users u ON u.user_id=p.owner_id WHERE u.role <> 'CUSTOMER')
        THROW 51002, 'Pet owner must have CUSTOMER role.', 1;
    IF EXISTS (SELECT 1 FROM dbo.StaffSkills s JOIN dbo.Users u ON u.user_id=s.staff_id WHERE u.role <> 'STAFF')
       OR EXISTS (SELECT 1 FROM dbo.Shifts s JOIN dbo.Users u ON u.user_id=s.staff_id WHERE u.role <> 'STAFF')
        THROW 51003, 'Skills and shifts require STAFF role.', 1;
    IF EXISTS (SELECT 1 FROM dbo.Shifts a JOIN dbo.Shifts b ON a.staff_id=b.staff_id
        AND a.work_date=b.work_date AND a.shift_id<b.shift_id
        AND a.start_time<b.end_time AND b.start_time<a.end_time)
        THROW 51004, 'Staff shifts overlap.', 1;

    IF EXISTS (SELECT 1 FROM dbo.AppointmentServices s JOIN dbo.Appointments a ON a.appointment_id=s.appointment_id
        WHERE a.appointment_type <> 'SERVICE')
       OR EXISTS (SELECT 1 FROM dbo.BoardingDetails b JOIN dbo.Appointments a ON a.appointment_id=b.appointment_id
        WHERE a.appointment_type <> 'BOARDING')
        THROW 51005, 'Detail table does not match appointment type.', 1;

    IF EXISTS (SELECT 1 FROM dbo.Appointments a WHERE a.status <> 'DRAFT' AND
        ((a.appointment_type='SERVICE' AND NOT EXISTS
            (SELECT 1 FROM dbo.AppointmentServices s WHERE s.appointment_id=a.appointment_id)) OR
         (a.appointment_type='BOARDING' AND NOT EXISTS
            (SELECT 1 FROM dbo.BoardingDetails b WHERE b.appointment_id=a.appointment_id))))
        THROW 51006, 'Published appointment requires its details.', 1;

    IF EXISTS (SELECT 1 FROM dbo.Appointments a WHERE a.status <> 'DRAFT' AND a.subtotal_amount <>
        CASE WHEN a.appointment_type='BOARDING' THEN
            (SELECT CONVERT(DECIMAL(12,2), DATEDIFF(DAY,b.check_in_date,b.check_out_date)*b.daily_rate_at_booking)
             FROM dbo.BoardingDetails b WHERE b.appointment_id=a.appointment_id)
        WHEN a.combo_id IS NOT NULL THEN a.combo_price_at_booking
        ELSE (SELECT SUM(s.price_at_booking) FROM dbo.AppointmentServices s WHERE s.appointment_id=a.appointment_id) END)
        THROW 51007, 'Subtotal must match the immutable booking quote.', 1;

    IF EXISTS (SELECT 1 FROM dbo.Appointments a JOIN dbo.Users u ON u.user_id=a.customer_id
        WHERE a.status IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS') AND u.is_active=0)
        THROW 51008, 'Active appointments require an active customer.', 1;

    IF EXISTS (SELECT 1 FROM dbo.AppointmentServices s JOIN dbo.Appointments a ON a.appointment_id=s.appointment_id
        JOIN dbo.Users u ON u.user_id=s.staff_id
        WHERE a.status IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS') AND s.line_status <> 'CANCELLED' AND
        (u.is_active=0 OR CONVERT(DATE,s.scheduled_start)<>CONVERT(DATE,s.scheduled_end) OR
         NOT EXISTS (SELECT 1 FROM dbo.Shifts h WHERE h.staff_id=s.staff_id
             AND h.work_date=CONVERT(DATE,s.scheduled_start)
             AND h.start_time<=CONVERT(TIME,s.scheduled_start) AND h.end_time>=CONVERT(TIME,s.scheduled_end)) OR
         NOT EXISTS (SELECT 1 FROM dbo.BusinessHours h
             WHERE h.day_of_week=((DATEDIFF(DAY,CONVERT(DATE,'19000107',112),CONVERT(DATE,s.scheduled_start))%7)+7)%7
             AND h.is_closed=0 AND h.open_time<=CONVERT(TIME,s.scheduled_start)
             AND h.close_time>=CONVERT(TIME,s.scheduled_end))))
        THROW 51009, 'Service must fit an active staff shift and business hours on one day.', 1;

    IF EXISTS (SELECT 1 FROM dbo.AppointmentServices x JOIN dbo.Appointments ax ON ax.appointment_id=x.appointment_id
        JOIN dbo.AppointmentServices y ON
          (x.appointment_id<y.appointment_id OR (x.appointment_id=y.appointment_id AND x.service_id<y.service_id))
          AND x.scheduled_start<y.scheduled_end AND y.scheduled_start<x.scheduled_end
        JOIN dbo.Appointments ay ON ay.appointment_id=y.appointment_id
        WHERE ax.status IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS')
          AND ay.status IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS')
          AND x.line_status<>'CANCELLED' AND y.line_status<>'CANCELLED'
          AND (x.staff_id=y.staff_id OR ax.pet_id=ay.pet_id))
        THROW 51010, 'Staff or pet already has an overlapping service.', 1;

    IF EXISTS (SELECT 1 FROM dbo.BoardingDetails b JOIN dbo.Appointments a ON a.appointment_id=b.appointment_id
        JOIN dbo.Rooms r ON r.room_id=b.room_id
        WHERE a.status IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS') AND r.status='MAINTENANCE')
        THROW 51011, 'Room under maintenance has an active booking.', 1;
    IF EXISTS (SELECT 1 FROM dbo.BoardingDetails x JOIN dbo.Appointments ax ON ax.appointment_id=x.appointment_id
        JOIN dbo.BoardingDetails y ON x.appointment_id<y.appointment_id
          AND x.check_in_date<y.check_out_date AND y.check_in_date<x.check_out_date
        JOIN dbo.Appointments ay ON ay.appointment_id=y.appointment_id
        WHERE ax.status IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS')
          AND ay.status IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS')
          AND (x.room_id=y.room_id OR ax.pet_id=ay.pet_id))
        THROW 51012, 'Room or pet already has an overlapping stay.', 1;
    IF EXISTS (SELECT 1 FROM dbo.BoardingDetails b JOIN dbo.Appointments ab ON ab.appointment_id=b.appointment_id
        JOIN dbo.Appointments a ON a.pet_id=ab.pet_id
        JOIN dbo.AppointmentServices s ON s.appointment_id=a.appointment_id
        WHERE ab.status IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS')
          AND a.status IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS') AND s.line_status<>'CANCELLED'
          AND s.scheduled_start<CONVERT(DATETIME2,b.check_out_date)
          AND s.scheduled_end>CONVERT(DATETIME2,b.check_in_date))
        THROW 51013, 'Pet has overlapping service and boarding appointments.', 1;

    IF EXISTS (SELECT 1 FROM dbo.Appointments a WHERE a.status='COMPLETED' AND
         ((a.appointment_type='SERVICE' AND EXISTS (SELECT 1 FROM dbo.AppointmentServices s
             WHERE s.appointment_id=a.appointment_id AND s.line_status NOT IN ('COMPLETED','CANCELLED'))) OR
          (a.appointment_type='BOARDING' AND EXISTS (SELECT 1 FROM dbo.BoardingDetails b
             WHERE b.appointment_id=a.appointment_id AND (b.actual_check_in IS NULL OR b.actual_check_out IS NULL)))))
        THROW 51014, 'Complete service lines or record boarding check-out first.', 1;
    IF EXISTS (SELECT 1 FROM dbo.Reviews r JOIN dbo.Appointments a ON a.appointment_id=r.appointment_id
        WHERE a.status<>'COMPLETED')
        THROW 51015, 'Only completed appointments can be reviewed.', 1;

    IF EXISTS (SELECT 1 FROM dbo.Payments p JOIN dbo.Appointments a ON a.appointment_id=p.appointment_id
        WHERE p.payment_type='CHARGE' AND a.status='DRAFT')
        THROW 51016, 'Cannot charge a draft appointment.', 1;
    IF EXISTS (SELECT 1 FROM dbo.Payments p LEFT JOIN dbo.Payments original ON original.payment_id=p.original_payment_id
        WHERE p.payment_type='REFUND' AND
        (original.payment_id IS NULL OR original.payment_type<>'CHARGE' OR original.status<>'PAID'
         OR original.appointment_id<>p.appointment_id OR original.method<>p.method OR p.amount>original.amount))
        THROW 51017, 'Refund must reference a paid charge of the same appointment and method.', 1;
    IF EXISTS (SELECT 1 FROM dbo.Payments p JOIN dbo.Appointments a ON a.appointment_id=p.appointment_id
        WHERE p.payment_type='CHARGE' AND p.status IN ('PENDING','PAID')
        GROUP BY p.appointment_id,a.total_amount HAVING SUM(p.amount)>a.total_amount)
        THROW 51018, 'Reserved or captured charges exceed the appointment total.', 1;
    IF EXISTS (SELECT 1 FROM dbo.Payments r JOIN dbo.Payments p ON p.payment_id=r.original_payment_id
        WHERE r.payment_type='REFUND' AND r.status IN ('PENDING','PAID')
        GROUP BY r.original_payment_id,p.amount HAVING SUM(r.amount)>p.amount)
        THROW 51019, 'Reserved or settled refunds exceed the original captured charge.', 1;
END;
GO
CREATE TRIGGER dbo.TR_Appointments_Integrity ON dbo.Appointments AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF TRIGGER_NESTLEVEL(OBJECT_ID('dbo.TR_Appointments_Integrity'),'AFTER','DML')>1 RETURN;
    IF EXISTS (SELECT 1 FROM deleted d LEFT JOIN inserted i ON i.appointment_id=d.appointment_id
        WHERE i.appointment_id IS NULL AND d.status<>'DRAFT')
        THROW 51020, 'Published appointments cannot be deleted.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.appointment_id=i.appointment_id
        WHERE d.status<>'DRAFT' AND (i.customer_id<>d.customer_id OR i.pet_id<>d.pet_id
        OR i.appointment_type<>d.appointment_type OR ISNULL(i.combo_id,-1)<>ISNULL(d.combo_id,-1)
        OR ISNULL(i.combo_price_at_booking,-1)<>ISNULL(d.combo_price_at_booking,-1)
        OR i.subtotal_amount<>d.subtotal_amount OR i.adjustment_amount<>d.adjustment_amount))
        THROW 51021, 'Published booking identity and quote are immutable; cancel and rebook.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.appointment_id=i.appointment_id
        WHERE i.status<>d.status AND NOT (
            (d.status='DRAFT' AND i.status='PENDING') OR
            (d.status='PENDING' AND i.status IN ('CONFIRMED','CANCELLED','NO_SHOW')) OR
            (d.status='CONFIRMED' AND i.status IN ('CHECKED_IN','CANCELLED','NO_SHOW')) OR
            (d.status='CHECKED_IN' AND i.status IN ('IN_PROGRESS','COMPLETED','CANCELLED')) OR
            (d.status='IN_PROGRESS' AND i.status IN ('COMPLETED','CANCELLED'))))
        THROW 51022, 'Invalid appointment status transition.', 1;
    -- Check membership once when the quote is frozen. Later catalog changes do not rewrite history.
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.appointment_id=i.appointment_id
        WHERE d.status='DRAFT' AND i.status='PENDING' AND i.combo_id IS NOT NULL AND
        (EXISTS (SELECT cs.service_id FROM dbo.ComboServices cs WHERE cs.combo_id=i.combo_id
                 EXCEPT SELECT s.service_id FROM dbo.AppointmentServices s WHERE s.appointment_id=i.appointment_id)
         OR EXISTS (SELECT s.service_id FROM dbo.AppointmentServices s WHERE s.appointment_id=i.appointment_id
                    EXCEPT SELECT cs.service_id FROM dbo.ComboServices cs WHERE cs.combo_id=i.combo_id)))
        THROW 51023, 'Booked service set must exactly match the combo.', 1;
    EXEC dbo.AssertPetCareIntegrity;
    UPDATE a SET updated_at=SYSDATETIME() FROM dbo.Appointments a JOIN inserted i ON i.appointment_id=a.appointment_id;
END;
GO
CREATE TRIGGER dbo.TR_AppointmentServices_Integrity ON dbo.AppointmentServices AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i LEFT JOIN deleted d
        ON d.appointment_id=i.appointment_id AND d.service_id=i.service_id
        JOIN dbo.Appointments a ON a.appointment_id=i.appointment_id
        WHERE a.status<>'DRAFT' AND (d.appointment_id IS NULL OR i.staff_id<>d.staff_id
        OR i.scheduled_start<>d.scheduled_start OR i.scheduled_end<>d.scheduled_end OR i.price_at_booking<>d.price_at_booking))
       OR EXISTS (SELECT 1 FROM deleted d LEFT JOIN inserted i
        ON d.appointment_id=i.appointment_id AND d.service_id=i.service_id
        JOIN dbo.Appointments a ON a.appointment_id=d.appointment_id
        WHERE a.status<>'DRAFT' AND i.appointment_id IS NULL)
        THROW 51024, 'Published service identity, time and price cannot change.', 1;
    EXEC dbo.AssertPetCareIntegrity;
    UPDATE a SET updated_at=SYSDATETIME() FROM dbo.Appointments a WHERE a.appointment_id IN
        (SELECT appointment_id FROM inserted UNION SELECT appointment_id FROM deleted);
END;
GO
CREATE TRIGGER dbo.TR_BoardingDetails_Integrity ON dbo.BoardingDetails AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i LEFT JOIN deleted d ON d.appointment_id=i.appointment_id
        JOIN dbo.Appointments a ON a.appointment_id=i.appointment_id WHERE a.status<>'DRAFT' AND
        (d.appointment_id IS NULL OR i.room_id<>d.room_id OR i.check_in_date<>d.check_in_date
         OR i.check_out_date<>d.check_out_date OR i.daily_rate_at_booking<>d.daily_rate_at_booking))
       OR EXISTS (SELECT 1 FROM deleted d LEFT JOIN inserted i ON i.appointment_id=d.appointment_id
        JOIN dbo.Appointments a ON a.appointment_id=d.appointment_id
        WHERE a.status<>'DRAFT' AND i.appointment_id IS NULL)
        THROW 51025, 'Published room, dates and rate cannot change.', 1;
    EXEC dbo.AssertPetCareIntegrity;
    UPDATE a SET updated_at=SYSDATETIME() FROM dbo.Appointments a WHERE a.appointment_id IN
        (SELECT appointment_id FROM inserted UNION SELECT appointment_id FROM deleted);
END;
GO
CREATE TRIGGER dbo.TR_Payments_Integrity ON dbo.Payments AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted d LEFT JOIN inserted i ON i.payment_id=d.payment_id
        WHERE i.payment_id IS NULL OR i.appointment_id<>d.appointment_id OR i.amount<>d.amount
        OR i.method<>d.method OR i.payment_key<>d.payment_key OR i.payment_type<>d.payment_type
        OR ISNULL(i.original_payment_id,-1)<>ISNULL(d.original_payment_id,-1)
        OR ISNULL(i.transaction_ref,N'')<>ISNULL(d.transaction_ref,N'')
        OR (d.status<>'PENDING' AND i.status<>d.status)
        OR (d.paid_at IS NOT NULL AND (i.paid_at IS NULL OR i.paid_at<>d.paid_at)))
        THROW 51026, 'Payment identity is immutable; settled/failed attempts cannot be rewritten.', 1;
    EXEC dbo.AssertPetCareIntegrity;
END;
GO
-- Master-data changes must not invalidate existing active appointments.
DECLARE @table SYSNAME, @ddl NVARCHAR(MAX);
DECLARE validation_tables CURSOR LOCAL FAST_FORWARD FOR
    SELECT name FROM (VALUES ('Users'),('Pets'),('StaffSkills'),('Shifts'),('BusinessHours'),('Rooms'),('Reviews')) t(name);
OPEN validation_tables;
FETCH NEXT FROM validation_tables INTO @table;
WHILE @@FETCH_STATUS=0
BEGIN
    SET @ddl=N'CREATE TRIGGER dbo.'+QUOTENAME('TR_'+@table+'_Integrity')+N' ON dbo.'+QUOTENAME(@table)+
        N' AFTER INSERT,UPDATE,DELETE AS BEGIN SET NOCOUNT ON; EXEC dbo.AssertPetCareIntegrity; END;';
    EXEC sys.sp_executesql @ddl;
    FETCH NEXT FROM validation_tables INTO @table;
END;
CLOSE validation_tables;
DEALLOCATE validation_tables;
GO

CREATE PROCEDURE dbo.BookServiceAppointment
    @customer_id INT,
    @pet_id INT,
    @items dbo.ServiceBookingItems READONLY,
    @combo_id INT = NULL,
    @appointment_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
    SET @appointment_id=NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        IF NOT EXISTS (SELECT 1 FROM @items) OR (SELECT COUNT(*) FROM @items)>100
            THROW 51030, 'Supply between 1 and 100 distinct services.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.Pets p JOIN dbo.Users u ON u.user_id=p.owner_id
            WHERE p.pet_id=@pet_id AND p.owner_id=@customer_id AND u.role='CUSTOMER' AND u.is_active=1)
            THROW 51031, 'Pet must belong to an active customer.', 1;
        IF EXISTS (SELECT 1 FROM @items i LEFT JOIN dbo.Services s ON s.service_id=i.service_id
            LEFT JOIN dbo.StaffSkills k ON k.service_id=i.service_id AND k.staff_id=i.staff_id
            LEFT JOIN dbo.Users u ON u.user_id=i.staff_id
            WHERE s.service_id IS NULL OR s.is_active=0 OR s.category='BOARDING' OR k.staff_id IS NULL
                OR u.role<>'STAFF' OR u.is_active=0
                OR i.scheduled_end<>DATEADD(MINUTE,s.duration_minutes,i.scheduled_start))
            THROW 51032, 'Invalid service, staff skill or configured service duration.', 1;
        DECLARE @combo_price DECIMAL(10,2)=NULL, @subtotal DECIMAL(12,2);
        IF @combo_id IS NOT NULL
        BEGIN
            SELECT @combo_price=price FROM dbo.Combos WHERE combo_id=@combo_id AND is_active=1;
            IF @combo_price IS NULL THROW 51033, 'Combo is missing or inactive.', 1;
            IF EXISTS (SELECT service_id FROM dbo.ComboServices WHERE combo_id=@combo_id EXCEPT SELECT service_id FROM @items)
                OR EXISTS (SELECT service_id FROM @items EXCEPT SELECT service_id FROM dbo.ComboServices WHERE combo_id=@combo_id)
                THROW 51023, 'Booked service set must exactly match the combo.', 1;
            SET @subtotal=@combo_price;
        END
        ELSE
            SELECT @subtotal=SUM(CONVERT(DECIMAL(12,2),s.price)) FROM @items i JOIN dbo.Services s ON s.service_id=i.service_id;
        INSERT dbo.Appointments(customer_id,pet_id,appointment_type,combo_id,status,subtotal_amount,combo_price_at_booking)
            VALUES(@customer_id,@pet_id,'SERVICE',@combo_id,'DRAFT',@subtotal,@combo_price);
        SET @appointment_id=CONVERT(INT,SCOPE_IDENTITY());
        INSERT dbo.AppointmentServices(appointment_id,service_id,staff_id,scheduled_start,scheduled_end,price_at_booking)
            SELECT @appointment_id,i.service_id,i.staff_id,i.scheduled_start,i.scheduled_end,s.price
            FROM @items i JOIN dbo.Services s ON s.service_id=i.service_id;
        UPDATE dbo.Appointments SET status='PENDING' WHERE appointment_id=@appointment_id;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        SET @appointment_id=NULL;
        THROW;
    END CATCH;
END;
GO
CREATE PROCEDURE dbo.BookBoardingAppointment
    @customer_id INT,
    @pet_id INT,
    @room_id INT,
    @check_in_date DATE,
    @check_out_date DATE,
    @appointment_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
    SET @appointment_id=NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        IF @check_in_date IS NULL OR @check_out_date IS NULL OR @check_in_date>=@check_out_date
            THROW 51034, 'Check-out must be after check-in.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.Pets p JOIN dbo.Users u ON u.user_id=p.owner_id
            WHERE p.pet_id=@pet_id AND p.owner_id=@customer_id AND u.role='CUSTOMER' AND u.is_active=1)
            THROW 51031, 'Pet must belong to an active customer.', 1;
        DECLARE @rate DECIMAL(10,2);
        SELECT @rate=daily_rate FROM dbo.Rooms WHERE room_id=@room_id AND status<>'MAINTENANCE';
        IF @rate IS NULL THROW 51035, 'Room does not exist or is under maintenance.', 1;
        INSERT dbo.Appointments(customer_id,pet_id,appointment_type,status,subtotal_amount)
            VALUES(@customer_id,@pet_id,'BOARDING','DRAFT',CONVERT(DECIMAL(12,2),DATEDIFF(DAY,@check_in_date,@check_out_date)*@rate));
        SET @appointment_id=CONVERT(INT,SCOPE_IDENTITY());
        INSERT dbo.BoardingDetails(appointment_id,room_id,check_in_date,check_out_date,daily_rate_at_booking)
            VALUES(@appointment_id,@room_id,@check_in_date,@check_out_date,@rate);
        UPDATE dbo.Appointments SET status='PENDING' WHERE appointment_id=@appointment_id;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        SET @appointment_id=NULL;
        THROW;
    END CATCH;
END;
GO
CREATE PROCEDURE dbo.SetAppointmentStatus
    @appointment_id INT,
    @status VARCHAR(20),
    @cancel_reason NVARCHAR(255)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        DECLARE @old VARCHAR(20), @type VARCHAR(10), @event_time DATETIME2=SYSDATETIME();
        SELECT @old=status,@type=appointment_type FROM dbo.Appointments WHERE appointment_id=@appointment_id;
        IF @old IS NULL THROW 51036, 'Appointment does not exist.', 1;
        IF @status IS NULL OR @status NOT IN ('CONFIRMED','CHECKED_IN','IN_PROGRESS','COMPLETED','CANCELLED','NO_SHOW')
            THROW 51022, 'Invalid appointment status transition.', 1;
        IF @status='CANCELLED' AND NULLIF(LTRIM(RTRIM(@cancel_reason)),N'') IS NULL
            THROW 51037, 'Cancellation reason is required.', 1;
        IF @status=@old BEGIN COMMIT; RETURN; END;
        -- Check before changing child states, in addition to the parent trigger.
        IF NOT ((@old='PENDING' AND @status IN ('CONFIRMED','CANCELLED','NO_SHOW')) OR
            (@old='CONFIRMED' AND @status IN ('CHECKED_IN','CANCELLED','NO_SHOW')) OR
            (@old='CHECKED_IN' AND @status IN ('IN_PROGRESS','COMPLETED','CANCELLED')) OR
            (@old='IN_PROGRESS' AND @status IN ('COMPLETED','CANCELLED')))
            THROW 51022, 'Invalid appointment status transition.', 1;
        IF @type='SERVICE'
        BEGIN
            IF @status='IN_PROGRESS'
                UPDATE dbo.AppointmentServices SET line_status='IN_PROGRESS'
                    WHERE appointment_id=@appointment_id AND line_status='PENDING';
            IF @status='COMPLETED'
                UPDATE dbo.AppointmentServices SET line_status='COMPLETED'
                    WHERE appointment_id=@appointment_id AND line_status IN ('PENDING','IN_PROGRESS');
            IF @status IN ('CANCELLED','NO_SHOW')
                UPDATE dbo.AppointmentServices SET line_status='CANCELLED'
                    WHERE appointment_id=@appointment_id AND line_status IN ('PENDING','IN_PROGRESS');
        END
        ELSE
        BEGIN
            IF @status='CHECKED_IN'
                UPDATE dbo.BoardingDetails SET actual_check_in=@event_time WHERE appointment_id=@appointment_id;
            IF @status='COMPLETED'
                UPDATE dbo.BoardingDetails SET actual_check_out=@event_time WHERE appointment_id=@appointment_id;
        END;
        UPDATE dbo.Appointments SET status=@status,cancel_reason=CASE WHEN @status='CANCELLED' THEN @cancel_reason ELSE NULL END
            WHERE appointment_id=@appointment_id;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
-- Payment procedures are granted only to a trusted payment backend role.
-- They record verified cash/provider outcomes; they do not contact a payment provider.
CREATE PROCEDURE dbo.RecordPayment
    @appointment_id INT,
    @amount DECIMAL(12,2),
    @method VARCHAR(10),
    @payment_key UNIQUEIDENTIFIER,
    @payment_id INT OUTPUT,
    @payment_type VARCHAR(6)='CHARGE',
    @original_payment_id INT=NULL,
    @transaction_ref NVARCHAR(100)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
    SET @payment_id=NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        IF @payment_key IS NULL THROW 51038, 'A stable payment idempotency key is required.', 1;
        SELECT @payment_id=payment_id FROM dbo.Payments WHERE payment_key=@payment_key;
        IF @payment_id IS NOT NULL
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.Payments WHERE payment_id=@payment_id AND appointment_id=@appointment_id
                AND amount=@amount AND method=@method AND payment_type=@payment_type
                AND ISNULL(original_payment_id,-1)=ISNULL(@original_payment_id,-1)
                AND ISNULL(transaction_ref,N'')=ISNULL(@transaction_ref,N''))
                THROW 51039, 'Idempotency key was already used for a different payment.', 1;
            COMMIT; RETURN;
        END;
        IF NOT EXISTS (SELECT 1 FROM dbo.Appointments WHERE appointment_id=@appointment_id AND status<>'DRAFT')
            THROW 51040, 'A published appointment is required.', 1;
        IF @method='ONLINE' AND NULLIF(LTRIM(RTRIM(@transaction_ref)),N'') IS NULL
            THROW 51041, 'Online payments require a provider transaction reference.', 1;
        INSERT dbo.Payments(appointment_id,amount,method,payment_key,payment_type,original_payment_id,transaction_ref)
            VALUES(@appointment_id,@amount,@method,@payment_key,@payment_type,@original_payment_id,@transaction_ref);
        SET @payment_id=CONVERT(INT,SCOPE_IDENTITY());
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        SET @payment_id=NULL;
        THROW;
    END CATCH;
END;
GO
CREATE PROCEDURE dbo.SetPaymentStatus @payment_id INT,@status VARCHAR(10)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        DECLARE @old VARCHAR(10);
        SELECT @old=status FROM dbo.Payments WHERE payment_id=@payment_id;
        IF @old IS NULL THROW 51042, 'Payment does not exist.', 1;
        IF @status IS NULL OR @status NOT IN ('PAID','FAILED') THROW 51043, 'Invalid payment outcome.', 1;
        IF @old=@status BEGIN COMMIT; RETURN; END;
        IF @old<>'PENDING' THROW 51043, 'Final payment outcomes cannot be changed.', 1;
        UPDATE dbo.Payments SET status=@status,paid_at=CASE WHEN @status='PAID' THEN SYSDATETIME() ELSE NULL END
            WHERE payment_id=@payment_id;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
CREATE PROCEDURE dbo.SubmitReview
    @appointment_id INT,@customer_id INT,@rating TINYINT,@comment NVARCHAR(1000)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        IF NOT EXISTS (SELECT 1 FROM dbo.Appointments WHERE appointment_id=@appointment_id
            AND customer_id=@customer_id AND status='COMPLETED')
            THROW 51044, 'Only the appointment customer may review a completed appointment.', 1;
        INSERT dbo.Reviews(appointment_id,customer_id,rating,comment) VALUES(@appointment_id,@customer_id,@rating,@comment);
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
-- Empty database roles only; no logins/users are created or assigned automatically.
CREATE ROLE petcare_booking_app AUTHORIZATION dbo;
CREATE ROLE petcare_payment_app AUTHORIZATION dbo;
GRANT SELECT, INSERT, UPDATE ON dbo.Users TO petcare_booking_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.Pets TO petcare_booking_app;
GRANT SELECT ON dbo.Payments TO petcare_payment_app;
GRANT EXECUTE ON dbo.BookServiceAppointment TO petcare_booking_app;
GRANT EXECUTE ON dbo.BookBoardingAppointment TO petcare_booking_app;
GRANT EXECUTE ON dbo.SetAppointmentStatus TO petcare_booking_app;
GRANT EXECUTE ON dbo.SubmitReview TO petcare_booking_app;
GRANT EXECUTE,REFERENCES ON TYPE::dbo.ServiceBookingItems TO petcare_booking_app;
GRANT EXECUTE ON dbo.RecordPayment TO petcare_payment_app;
GRANT EXECUTE ON dbo.SetPaymentStatus TO petcare_payment_app;
COMMIT;
GO

-- =========================================================
-- PetCare - Account management procedures (admin backend).
-- Incremental migration: safe to re-run on the existing live
-- PetCare database (unlike petcare.sql, which only installs
-- into an empty database).
-- =========================================================
USE [PetCare];
GO

-- Dedicated role for the account-management (admin) backend connection.
-- Mutations go through procedures only, matching the existing
-- petcare_booking_app / petcare_payment_app pattern.
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'petcare_admin_app' AND type = 'R')
    EXEC(N'CREATE ROLE petcare_admin_app AUTHORIZATION dbo;');
GO
DENY INSERT, UPDATE, DELETE ON SCHEMA::dbo TO petcare_admin_app;
GO

CREATE OR ALTER PROCEDURE dbo.FindAccountByIdentifier
    @identifier NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT user_id, full_name, email, phone, password_hash, role, is_active, created_at
    FROM dbo.Users
    WHERE email = @identifier OR phone = @identifier;
END;
GO

CREATE OR ALTER PROCEDURE dbo.ListAccounts
AS
BEGIN
    SET NOCOUNT ON;
    SELECT user_id, full_name, email, phone, role, is_active, created_at
    FROM dbo.Users
    ORDER BY user_id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.GetAccountById
    @user_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT user_id, full_name, email, phone, role, is_active, created_at
    FROM dbo.Users
    WHERE user_id = @user_id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.CreateAccount
    @full_name NVARCHAR(100),
    @email NVARCHAR(100),
    @phone NVARCHAR(20),
    @password_hash NVARCHAR(255),
    @role VARCHAR(20),
    @user_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @user_id = NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF EXISTS (SELECT 1 FROM dbo.Users WHERE email = @email)
            THROW 51050, 'Email already registered.', 1;
        INSERT INTO dbo.Users(full_name, email, phone, password_hash, role, is_active)
        VALUES (@full_name, @email, @phone, @password_hash, @role, 1);
        SET @user_id = CONVERT(INT, SCOPE_IDENTITY());
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        SET @user_id = NULL;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.UpdateAccount
    @user_id INT,
    @full_name NVARCHAR(100),
    @email NVARCHAR(100),
    @phone NVARCHAR(20),
    @role VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE user_id = @user_id)
            THROW 51051, 'Account does not exist.', 1;
        IF EXISTS (SELECT 1 FROM dbo.Users WHERE email = @email AND user_id <> @user_id)
            THROW 51050, 'Email already registered.', 1;
        UPDATE dbo.Users
        SET full_name = @full_name, email = @email, phone = @phone, role = @role
        WHERE user_id = @user_id;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.SetAccountActive
    @user_id INT,
    @is_active BIT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE user_id = @user_id)
            THROW 51051, 'Account does not exist.', 1;
        UPDATE dbo.Users SET is_active = @is_active WHERE user_id = @user_id;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.ResetAccountPassword
    @user_id INT,
    @password_hash NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE user_id = @user_id)
            THROW 51051, 'Account does not exist.', 1;
        UPDATE dbo.Users SET password_hash = @password_hash WHERE user_id = @user_id;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

GRANT EXECUTE ON dbo.FindAccountByIdentifier TO petcare_admin_app;
GRANT EXECUTE ON dbo.ListAccounts         TO petcare_admin_app;
GRANT EXECUTE ON dbo.GetAccountById       TO petcare_admin_app;
GRANT EXECUTE ON dbo.CreateAccount        TO petcare_admin_app;
GRANT EXECUTE ON dbo.UpdateAccount        TO petcare_admin_app;
GRANT EXECUTE ON dbo.SetAccountActive     TO petcare_admin_app;
GRANT EXECUTE ON dbo.ResetAccountPassword TO petcare_admin_app;
GO

-- The app currently connects as a single login (petcare_backend) for every
-- feature, so it also needs this role to run account management and login.
IF DATABASE_PRINCIPAL_ID(N'petcare_backend') IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM sys.database_role_members rm
    JOIN sys.database_principals r ON r.principal_id = rm.role_principal_id
    JOIN sys.database_principals m ON m.principal_id = rm.member_principal_id
    WHERE r.name = N'petcare_admin_app' AND m.name = N'petcare_backend')
    ALTER ROLE petcare_admin_app ADD MEMBER petcare_backend;
GO

USE [PetCare];
GO

-- =========================================================================
-- CẤP QUYỀN ĐĂNG NHẬP / ĐĂNG KÝ CHO ROLE & USER TRÊN DATABASE PETCARE
-- Chạy script này bằng tài khoản quản trị (sa / Windows Admin) trên SQL Server
-- =========================================================================

-- 1. Gỡ lệnh DENY toàn cục trên SCHEMA::dbo (vì DENY trong SQL Server sẽ chặn mọi lệnh GRANT)
IF DATABASE_PRINCIPAL_ID('petcare_booking_app') IS NOT NULL
BEGIN
    REVOKE INSERT, UPDATE, DELETE ON SCHEMA::dbo FROM petcare_booking_app;
    GRANT SELECT, INSERT, UPDATE ON dbo.Users TO petcare_booking_app;
    GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.Pets TO petcare_booking_app;
    GRANT SELECT ON dbo.Services TO petcare_booking_app;
    GRANT SELECT ON dbo.Combos TO petcare_booking_app;
    GRANT SELECT ON dbo.ComboServices TO petcare_booking_app;
    GRANT SELECT ON dbo.BusinessHours TO petcare_booking_app;
    GRANT SELECT ON dbo.Rooms TO petcare_booking_app;
    GRANT SELECT ON dbo.Appointments TO petcare_booking_app;
    GRANT SELECT ON dbo.AppointmentServices TO petcare_booking_app;
    GRANT SELECT ON dbo.BoardingDetails TO petcare_booking_app;
    GRANT SELECT ON dbo.Reviews TO petcare_booking_app;
END;
GO

IF DATABASE_PRINCIPAL_ID('petcare_payment_app') IS NOT NULL
BEGIN
    REVOKE INSERT, UPDATE, DELETE ON SCHEMA::dbo FROM petcare_payment_app;
    GRANT SELECT ON dbo.Payments TO petcare_payment_app;
END;
GO

-- 2. Cấp quyền trực tiếp cho user petcare_backend (nếu đã tạo trong DB)
IF DATABASE_PRINCIPAL_ID('petcare_backend') IS NOT NULL
BEGIN
    REVOKE INSERT, UPDATE, DELETE ON SCHEMA::dbo FROM petcare_backend;
    GRANT SELECT, INSERT, UPDATE ON dbo.Users TO petcare_backend;
    GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.Pets TO petcare_backend;
END;
GO

-- 3. Stored Procedures quản lý tài khoản (Đăng ký / Đăng nhập / Quản trị)
CREATE OR ALTER PROCEDURE dbo.FindAccountByIdentifier
    @identifier NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @clean NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@identifier, N'')));
    DECLARE @cleanPhone NVARCHAR(100) = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(@clean, N' ', N''), N'-', N''), N'.', N''), N'(', N''), N')', N''), N'+84', N'0');

    SELECT TOP 1 user_id, full_name, email, phone, password_hash, role, is_active, created_at
    FROM dbo.Users
    WHERE (@clean <> N'' AND LOWER(email) = LOWER(@clean))
       OR (@cleanPhone <> N'' AND REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(ISNULL(phone, N''), N' ', N''), N'-', N''), N'.', N''), N'(', N''), N')', N''), N'+84', N'0') = @cleanPhone)
       OR (@clean <> N'' AND phone = @clean);
END;
GO

CREATE OR ALTER PROCEDURE dbo.GetAccountById
    @user_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT user_id, full_name, email, phone, password_hash, role, is_active, created_at
    FROM dbo.Users
    WHERE user_id = @user_id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.ListAccounts
AS
BEGIN
    SET NOCOUNT ON;
    SELECT user_id, full_name, email, phone, password_hash, role, is_active, created_at
    FROM dbo.Users
    ORDER BY created_at DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.CreateAccount
    @full_name NVARCHAR(100),
    @email NVARCHAR(100),
    @phone NVARCHAR(20),
    @password_hash NVARCHAR(255),
    @role VARCHAR(20),
    @user_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.Users (full_name, email, phone, password_hash, role, is_active)
    VALUES (@full_name, @email, @phone, @password_hash, ISNULL(@role, 'CUSTOMER'), 1);

    SET @user_id = CONVERT(INT, SCOPE_IDENTITY());
END;
GO

CREATE OR ALTER PROCEDURE dbo.UpdateAccount
    @user_id INT,
    @full_name NVARCHAR(100),
    @email NVARCHAR(100),
    @phone NVARCHAR(20),
    @role VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Users
    SET full_name = @full_name,
        email = @email,
        phone = @phone,
        role = @role
    WHERE user_id = @user_id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.SetAccountActive
    @user_id INT,
    @is_active BIT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Users
    SET is_active = @is_active
    WHERE user_id = @user_id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.ResetAccountPassword
    @user_id INT,
    @password_hash NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Users
    SET password_hash = @password_hash
    WHERE user_id = @user_id;
END;
GO

-- 4. Cấp quyền EXECUTE cho các role và user backend
IF DATABASE_PRINCIPAL_ID('petcare_booking_app') IS NOT NULL
BEGIN
    GRANT EXECUTE ON dbo.FindAccountByIdentifier TO petcare_booking_app;
    GRANT EXECUTE ON dbo.GetAccountById TO petcare_booking_app;
    GRANT EXECUTE ON dbo.ListAccounts TO petcare_booking_app;
    GRANT EXECUTE ON dbo.CreateAccount TO petcare_booking_app;
    GRANT EXECUTE ON dbo.UpdateAccount TO petcare_booking_app;
    GRANT EXECUTE ON dbo.SetAccountActive TO petcare_booking_app;
    GRANT EXECUTE ON dbo.ResetAccountPassword TO petcare_booking_app;
END;
GO

IF DATABASE_PRINCIPAL_ID('petcare_admin_app') IS NOT NULL
BEGIN
    GRANT EXECUTE ON dbo.FindAccountByIdentifier TO petcare_admin_app;
    GRANT EXECUTE ON dbo.GetAccountById TO petcare_admin_app;
    GRANT EXECUTE ON dbo.ListAccounts TO petcare_admin_app;
    GRANT EXECUTE ON dbo.CreateAccount TO petcare_admin_app;
    GRANT EXECUTE ON dbo.UpdateAccount TO petcare_admin_app;
    GRANT EXECUTE ON dbo.SetAccountActive TO petcare_admin_app;
    GRANT EXECUTE ON dbo.ResetAccountPassword TO petcare_admin_app;
END;
GO

IF DATABASE_PRINCIPAL_ID('petcare_backend') IS NOT NULL
BEGIN
    GRANT EXECUTE ON dbo.FindAccountByIdentifier TO petcare_backend;
    GRANT EXECUTE ON dbo.GetAccountById TO petcare_backend;
    GRANT EXECUTE ON dbo.ListAccounts TO petcare_backend;
    GRANT EXECUTE ON dbo.CreateAccount TO petcare_backend;
    GRANT EXECUTE ON dbo.UpdateAccount TO petcare_backend;
    GRANT EXECUTE ON dbo.SetAccountActive TO petcare_backend;
    GRANT EXECUTE ON dbo.ResetAccountPassword TO petcare_backend;
END;
GO

-- =========================================================
-- PetCare - Booking support procedures + demo seed data.
-- Incremental migration: safe to re-run on the existing live
-- PetCare database. Requires a DB-owner/sysadmin login, same
-- as database/petcare_accounts.sql.
-- =========================================================
USE [PetCare];
GO

-- Reuses the petcare_admin_app role created by petcare_accounts.sql
-- (petcare_backend is already a member of it).
CREATE OR ALTER PROCEDURE dbo.CreatePet
    @owner_id INT,
    @name NVARCHAR(100),
    @species NVARCHAR(50),
    @breed NVARCHAR(100) = NULL,
    @weight_kg DECIMAL(5,2) = NULL,
    @birth_date DATE = NULL,
    @pet_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @pet_id = NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE user_id = @owner_id AND role = 'CUSTOMER' AND is_active = 1)
            THROW 51060, 'Owner must be an active customer account.', 1;
        INSERT INTO dbo.Pets(owner_id, name, species, breed, weight_kg, birth_date)
        VALUES (@owner_id, @name, @species, @breed, @weight_kg, @birth_date);
        SET @pet_id = CONVERT(INT, SCOPE_IDENTITY());
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        SET @pet_id = NULL;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.ListActiveStaffForService
    @service_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT u.user_id, u.full_name
    FROM dbo.Users u
    JOIN dbo.StaffSkills sk ON sk.staff_id = u.user_id
    WHERE sk.service_id = @service_id AND u.role = 'STAFF' AND u.is_active = 1
    ORDER BY u.full_name;
END;
GO

GRANT EXECUTE ON dbo.CreatePet                 TO petcare_admin_app;
GRANT EXECUTE ON dbo.ListActiveStaffForService TO petcare_admin_app;
GO

-- =========================================================
-- PetCare - Customer Role Stored Procedures, Grants & Seed Data
-- Incremental migration: safe to re-run on the existing live
-- PetCare database (local SQLEXPRESS or remote SQL Server).
-- Run with a db_owner / sysadmin account.
-- =========================================================
USE [PetCare];
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============== 1. PET CRUD STORED PROCEDURES ==============
-- Keeps @medical_notes optional (default NULL) so older 7-parameter callers remain compatible.
CREATE OR ALTER PROCEDURE dbo.CreatePet
    @owner_id INT,
    @name NVARCHAR(100),
    @species NVARCHAR(50),
    @breed NVARCHAR(100) = NULL,
    @weight_kg DECIMAL(5,2) = NULL,
    @birth_date DATE = NULL,
    @pet_id INT OUTPUT,
    @medical_notes NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @pet_id = NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE user_id = @owner_id AND role = 'CUSTOMER' AND is_active = 1)
            THROW 51060, 'Owner must be an active customer account.', 1;
        INSERT INTO dbo.Pets(owner_id, name, species, breed, weight_kg, birth_date, medical_notes)
        VALUES (@owner_id, @name, @species, NULLIF(LTRIM(RTRIM(@breed)), N''), @weight_kg, @birth_date, NULLIF(LTRIM(RTRIM(@medical_notes)), N''));
        SET @pet_id = CONVERT(INT, SCOPE_IDENTITY());
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        SET @pet_id = NULL;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.UpdatePet
    @pet_id INT,
    @owner_id INT,
    @name NVARCHAR(100),
    @species NVARCHAR(50),
    @breed NVARCHAR(100) = NULL,
    @weight_kg DECIMAL(5,2) = NULL,
    @birth_date DATE = NULL,
    @medical_notes NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE user_id = @owner_id AND role = 'CUSTOMER' AND is_active = 1)
            THROW 51060, 'Owner must be an active customer account.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.Pets WHERE pet_id = @pet_id AND owner_id = @owner_id)
            THROW 51061, 'Pet does not exist or does not belong to this customer.', 1;

        UPDATE dbo.Pets
        SET name = @name,
            species = @species,
            breed = NULLIF(LTRIM(RTRIM(@breed)), N''),
            weight_kg = @weight_kg,
            birth_date = @birth_date,
            medical_notes = NULLIF(LTRIM(RTRIM(@medical_notes)), N'')
        WHERE pet_id = @pet_id AND owner_id = @owner_id;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.DeletePet
    @pet_id INT,
    @owner_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.Pets WHERE pet_id = @pet_id AND owner_id = @owner_id)
            THROW 51061, 'Pet does not exist or does not belong to this customer.', 1;
        IF EXISTS (SELECT 1 FROM dbo.Appointments WHERE pet_id = @pet_id)
            THROW 51062, 'Cannot delete a pet that already has appointments.', 1;

        DELETE FROM dbo.Pets WHERE pet_id = @pet_id AND owner_id = @owner_id;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

-- ============== 2. STAFF LOOKUP PROCEDURE ==============
CREATE OR ALTER PROCEDURE dbo.ListActiveStaffForService
    @service_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT u.user_id, u.full_name
    FROM dbo.Users u
    JOIN dbo.StaffSkills sk ON sk.staff_id = u.user_id
    WHERE sk.service_id = @service_id AND u.role = 'STAFF' AND u.is_active = 1
    ORDER BY u.full_name;
END;
GO

-- ============== 3. NOTIFICATIONS PROCEDURES ==============
CREATE OR ALTER PROCEDURE dbo.CreateNotification
    @user_id INT,
    @appointment_id INT = NULL,
    @type VARCHAR(20),
    @channel VARCHAR(10),
    @content NVARCHAR(500),
    @status VARCHAR(10) = 'SENT',
    @notification_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @notification_id = NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO dbo.Notifications(user_id, appointment_id, type, channel, content, status)
        VALUES (@user_id, @appointment_id, @type, @channel, @content, ISNULL(@status, 'SENT'));
        SET @notification_id = CONVERT(INT, SCOPE_IDENTITY());
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        SET @notification_id = NULL;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.ListUserNotifications
    @user_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT notification_id, user_id, appointment_id, type, channel, content, status, created_at
    FROM dbo.Notifications
    WHERE user_id = @user_id
    ORDER BY created_at DESC, notification_id DESC;
END;
GO

-- ============== 4. PERMISSIONS FOR APP ROLES & BACKEND LOGIN ==============
DECLARE @principal SYSNAME;
DECLARE principal_cursor CURSOR LOCAL FAST_FORWARD FOR
    SELECT name FROM (VALUES (N'petcare_booking_app'), (N'petcare_payment_app'), (N'petcare_admin_app'), (N'petcare_backend')) p(name)
    WHERE DATABASE_PRINCIPAL_ID(name) IS NOT NULL;

OPEN principal_cursor;
FETCH NEXT FROM principal_cursor INTO @principal;
WHILE @@FETCH_STATUS = 0
BEGIN
    DECLARE @sql NVARCHAR(MAX) =
        N'GRANT SELECT ON dbo.Users TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.Pets TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.Services TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.Combos TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.ComboServices TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.StaffSkills TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.Shifts TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.BusinessHours TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.Rooms TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.Appointments TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.AppointmentServices TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.BoardingDetails TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.Payments TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.Reviews TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.Notifications TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.CreatePet TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.UpdatePet TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.DeletePet TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.ListActiveStaffForService TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.CreateNotification TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.ListUserNotifications TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.BookServiceAppointment TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.BookBoardingAppointment TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.SetAppointmentStatus TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.SubmitReview TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE, REFERENCES ON TYPE::dbo.ServiceBookingItems TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.RecordPayment TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.SetPaymentStatus TO ' + QUOTENAME(@principal) + N';';
    EXEC sys.sp_executesql @sql;
    FETCH NEXT FROM principal_cursor INTO @principal;
END;
CLOSE principal_cursor;
DEALLOCATE principal_cursor;
GO

-- Administration catalog migration. No data reset, trigger disabling, or direct write grants.
USE PetCare;
GO
IF DATABASE_PRINCIPAL_ID(N'petcare_admin_app') IS NULL CREATE ROLE petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.AdminSaveServices
    @id INT,
    @name NVARCHAR(100),
    @description NVARCHAR(500),
    @category VARCHAR(20),
    @duration_minutes INT,
    @price DECIMAL(10,2),
    @is_active BIT,
    @saved_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        IF @id IS NULL
        BEGIN
            INSERT dbo.Services (name,description,category,duration_minutes,price,is_active) VALUES (@name,@description,@category,@duration_minutes,@price,@is_active);
            SET @saved_id=CONVERT(INT,SCOPE_IDENTITY());
        END
        ELSE
        BEGIN
            UPDATE dbo.Services SET name=@name,description=@description,category=@category,duration_minutes=@duration_minutes,price=@price,is_active=@is_active WHERE service_id=@id;
            IF @@ROWCOUNT=0 THROW 51101, 'Admin record does not exist.', 1;
            SET @saved_id=@id;
        END;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
GRANT EXECUTE ON dbo.AdminSaveServices TO petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.AdminDeleteServices @id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        DELETE dbo.Services WHERE service_id=@id;
        IF @@ROWCOUNT=0 THROW 51101, 'Admin record does not exist.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
GRANT EXECUTE ON dbo.AdminDeleteServices TO petcare_admin_app;
GRANT SELECT ON dbo.Services TO petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.AdminSaveCombos
    @id INT,
    @name NVARCHAR(100),
    @description NVARCHAR(500),
    @price DECIMAL(10,2),
    @is_active BIT,
    @saved_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        IF @id IS NULL
        BEGIN
            INSERT dbo.Combos (name,description,price,is_active) VALUES (@name,@description,@price,@is_active);
            SET @saved_id=CONVERT(INT,SCOPE_IDENTITY());
        END
        ELSE
        BEGIN
            UPDATE dbo.Combos SET name=@name,description=@description,price=@price,is_active=@is_active WHERE combo_id=@id;
            IF @@ROWCOUNT=0 THROW 51101, 'Admin record does not exist.', 1;
            SET @saved_id=@id;
        END;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
GRANT EXECUTE ON dbo.AdminSaveCombos TO petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.AdminDeleteCombos @id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        DELETE dbo.ComboServices WHERE combo_id=@id;
        DELETE dbo.Combos WHERE combo_id=@id;
        IF @@ROWCOUNT=0 THROW 51101, 'Admin record does not exist.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
GRANT EXECUTE ON dbo.AdminDeleteCombos TO petcare_admin_app;
GRANT SELECT ON dbo.Combos TO petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.AdminSaveRooms
    @id INT,
    @room_code NVARCHAR(20),
    @room_type NVARCHAR(50),
    @daily_rate DECIMAL(10,2),
    @status VARCHAR(20),
    @saved_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        IF @id IS NULL
        BEGIN
            INSERT dbo.Rooms (room_code,room_type,daily_rate,status) VALUES (@room_code,@room_type,@daily_rate,@status);
            SET @saved_id=CONVERT(INT,SCOPE_IDENTITY());
        END
        ELSE
        BEGIN
            UPDATE dbo.Rooms SET room_code=@room_code,room_type=@room_type,daily_rate=@daily_rate,status=@status WHERE room_id=@id;
            IF @@ROWCOUNT=0 THROW 51101, 'Admin record does not exist.', 1;
            SET @saved_id=@id;
        END;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
GRANT EXECUTE ON dbo.AdminSaveRooms TO petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.AdminDeleteRooms @id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        DELETE dbo.Rooms WHERE room_id=@id;
        IF @@ROWCOUNT=0 THROW 51101, 'Admin record does not exist.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
GRANT EXECUTE ON dbo.AdminDeleteRooms TO petcare_admin_app;
GRANT SELECT ON dbo.Rooms TO petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.AdminSaveShifts
    @id INT,
    @staff_id INT,
    @work_date DATE,
    @start_time TIME,
    @end_time TIME,
    @saved_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        IF @id IS NULL
        BEGIN
            INSERT dbo.Shifts (staff_id,work_date,start_time,end_time) VALUES (@staff_id,@work_date,@start_time,@end_time);
            SET @saved_id=CONVERT(INT,SCOPE_IDENTITY());
        END
        ELSE
        BEGIN
            UPDATE dbo.Shifts SET staff_id=@staff_id,work_date=@work_date,start_time=@start_time,end_time=@end_time WHERE shift_id=@id;
            IF @@ROWCOUNT=0 THROW 51101, 'Admin record does not exist.', 1;
            SET @saved_id=@id;
        END;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
GRANT EXECUTE ON dbo.AdminSaveShifts TO petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.AdminDeleteShifts @id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        DELETE dbo.Shifts WHERE shift_id=@id;
        IF @@ROWCOUNT=0 THROW 51101, 'Admin record does not exist.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
GRANT EXECUTE ON dbo.AdminDeleteShifts TO petcare_admin_app;
GRANT SELECT ON dbo.Shifts TO petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.AdminSavePets
    @id INT,
    @owner_id INT,
    @name NVARCHAR(100),
    @species NVARCHAR(50),
    @breed NVARCHAR(100),
    @weight_kg DECIMAL(5,2),
    @birth_date DATE,
    @medical_notes NVARCHAR(MAX),
    @saved_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        IF @id IS NULL
        BEGIN
            INSERT dbo.Pets (owner_id,name,species,breed,weight_kg,birth_date,medical_notes) VALUES (@owner_id,@name,@species,@breed,@weight_kg,@birth_date,@medical_notes);
            SET @saved_id=CONVERT(INT,SCOPE_IDENTITY());
        END
        ELSE
        BEGIN
            UPDATE dbo.Pets SET owner_id=@owner_id,name=@name,species=@species,breed=@breed,weight_kg=@weight_kg,birth_date=@birth_date,medical_notes=@medical_notes WHERE pet_id=@id;
            IF @@ROWCOUNT=0 THROW 51101, 'Admin record does not exist.', 1;
            SET @saved_id=@id;
        END;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
GRANT EXECUTE ON dbo.AdminSavePets TO petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.AdminDeletePets @id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        DELETE dbo.Pets WHERE pet_id=@id;
        IF @@ROWCOUNT=0 THROW 51101, 'Admin record does not exist.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
GRANT EXECUTE ON dbo.AdminDeletePets TO petcare_admin_app;
GRANT SELECT ON dbo.Pets TO petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.AdminSetComboServices @combo_id INT, @service_ids NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        IF ISJSON(@service_ids)<>1 THROW 51102, 'Invalid service list.', 1;
        IF NOT EXISTS(SELECT 1 FROM OPENJSON(@service_ids)) THROW 51102, 'Combo requires services.', 1;
        IF EXISTS(SELECT 1 FROM OPENJSON(@service_ids) j LEFT JOIN dbo.Services s ON s.service_id=TRY_CONVERT(INT,j.value)
                  WHERE s.service_id IS NULL OR s.category='BOARDING' OR s.is_active=0)
            THROW 51102, 'Combo requires active non-boarding services.', 1;
        DELETE dbo.ComboServices WHERE combo_id=@combo_id;
        INSERT dbo.ComboServices(combo_id,service_id)
            SELECT @combo_id,CONVERT(INT,value) FROM OPENJSON(@service_ids);
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
GRANT EXECUTE ON dbo.AdminSetComboServices TO petcare_admin_app;
GRANT SELECT ON dbo.ComboServices TO petcare_admin_app;
GRANT SELECT ON dbo.Users TO petcare_admin_app;
GO

CREATE OR ALTER PROCEDURE dbo.ConfirmCounterCash
    @payment_id INT,
    @actor_id INT,
    @appointment_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;

        IF NOT EXISTS (
            SELECT 1 FROM dbo.Users WITH (UPDLOCK, HOLDLOCK)
            WHERE user_id = @actor_id AND is_active = 1 AND role IN ('STAFF', 'ADMIN')
        )
            THROW 51042, 'Invalid cashier.', 1;

        IF NOT EXISTS (
            SELECT 1 FROM dbo.Payments p
            JOIN dbo.Appointments a ON a.appointment_id = p.appointment_id
            WHERE p.payment_id = @payment_id AND p.appointment_id = @appointment_id AND p.method = 'CASH'
              AND p.payment_type = 'CHARGE' AND p.status IN ('PENDING', 'PAID')
              AND a.status NOT IN ('DRAFT', 'CANCELLED', 'NO_SHOW')
        )
            THROW 51042, 'Cash payment is no longer payable.', 1;

        EXEC dbo.SetPaymentStatus @payment_id = @payment_id, @status = 'PAID';
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

IF DATABASE_PRINCIPAL_ID(N'petcare_payment_app') IS NOT NULL
    GRANT EXECUTE ON dbo.ConfirmCounterCash TO petcare_payment_app;
IF DATABASE_PRINCIPAL_ID(N'petcare_backend') IS NOT NULL
    GRANT EXECUTE ON dbo.ConfirmCounterCash TO petcare_backend;
GO

-- =========================================================
-- PetCare - Password reset tokens (Gmail SMTP "Quên mật khẩu")
-- Incremental migration: safe to re-run on the existing live
-- PetCare database. Run with a db_owner / sysadmin account.
-- =========================================================
USE [PetCare];
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.PasswordResetTokens', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.PasswordResetTokens (
        token_id    INT IDENTITY(1,1) PRIMARY KEY,
        user_id     INT NOT NULL REFERENCES dbo.Users(user_id),
        token_hash  CHAR(64) NOT NULL UNIQUE,  -- SHA-256 hex of the raw token mailed to the user
        expires_at  DATETIME2 NOT NULL,
        used_at     DATETIME2 NULL,
        created_at  DATETIME2 NOT NULL DEFAULT SYSDATETIME()
    );
    CREATE INDEX IX_PasswordResetTokens_UserId ON dbo.PasswordResetTokens(user_id);
END
GO

-- Invalidates any still-usable tokens for the user, then issues a fresh one.
CREATE OR ALTER PROCEDURE dbo.CreatePasswordResetToken
    @user_id INT,
    @token_hash CHAR(64),
    @expires_at DATETIME2
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE user_id = @user_id AND is_active = 1)
            THROW 51070, 'Account does not exist or is not active.', 1;
        DELETE FROM dbo.PasswordResetTokens WHERE user_id = @user_id AND used_at IS NULL;
        INSERT INTO dbo.PasswordResetTokens(user_id, token_hash, expires_at)
        VALUES (@user_id, @token_hash, @expires_at);
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

-- Atomically validates and marks a token used; returns @user_id = NULL when
-- the token is unknown, already used, or expired so the caller can reject it.
CREATE OR ALTER PROCEDURE dbo.ConsumePasswordResetToken
    @token_hash CHAR(64),
    @user_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @user_id = NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @user_id = user_id FROM dbo.PasswordResetTokens WITH (UPDLOCK, HOLDLOCK)
        WHERE token_hash = @token_hash AND used_at IS NULL AND expires_at > SYSDATETIME();
        IF @user_id IS NOT NULL
            UPDATE dbo.PasswordResetTokens SET used_at = SYSDATETIME() WHERE token_hash = @token_hash;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        SET @user_id = NULL;
        THROW;
    END CATCH
END;
GO

GRANT EXECUTE ON dbo.CreatePasswordResetToken  TO petcare_admin_app;
GRANT EXECUTE ON dbo.ConsumePasswordResetToken TO petcare_admin_app;
GO

-- =========================================================
-- PetCare - Email verification tokens (Gmail SMTP "xác thực
-- email khi đăng ký"). Incremental migration: safe to re-run
-- on the existing live PetCare database. Run with a db_owner
-- / sysadmin account, NOT petcare_backend.
-- =========================================================
USE [PetCare];
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.EmailVerificationTokens', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.EmailVerificationTokens (
        token_id    INT IDENTITY(1,1) PRIMARY KEY,
        user_id     INT NOT NULL REFERENCES dbo.Users(user_id),
        token_hash  CHAR(64) NOT NULL UNIQUE,  -- SHA-256 hex of the raw token mailed to the user
        expires_at  DATETIME2 NOT NULL,
        used_at     DATETIME2 NULL,
        created_at  DATETIME2 NOT NULL DEFAULT SYSDATETIME()
    );
    CREATE INDEX IX_EmailVerificationTokens_UserId ON dbo.EmailVerificationTokens(user_id);
END
GO

-- Invalidates any still-usable tokens for the user, then issues a fresh one.
CREATE OR ALTER PROCEDURE dbo.CreateEmailVerificationToken
    @user_id INT,
    @token_hash CHAR(64),
    @expires_at DATETIME2
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE user_id = @user_id)
            THROW 51071, 'Account does not exist.', 1;
        DELETE FROM dbo.EmailVerificationTokens WHERE user_id = @user_id AND used_at IS NULL;
        INSERT INTO dbo.EmailVerificationTokens(user_id, token_hash, expires_at)
        VALUES (@user_id, @token_hash, @expires_at);
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

-- Atomically validates and marks a token used; returns @user_id = NULL when
-- the token is unknown, already used, or expired so the caller can reject it.
CREATE OR ALTER PROCEDURE dbo.ConsumeEmailVerificationToken
    @token_hash CHAR(64),
    @user_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @user_id = NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @user_id = user_id FROM dbo.EmailVerificationTokens WITH (UPDLOCK, HOLDLOCK)
        WHERE token_hash = @token_hash AND used_at IS NULL AND expires_at > SYSDATETIME();
        IF @user_id IS NOT NULL
            UPDATE dbo.EmailVerificationTokens SET used_at = SYSDATETIME() WHERE token_hash = @token_hash;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        SET @user_id = NULL;
        THROW;
    END CATCH
END;
GO

GRANT EXECUTE ON dbo.CreateEmailVerificationToken  TO petcare_admin_app;
GRANT EXECUTE ON dbo.ConsumeEmailVerificationToken TO petcare_admin_app;
-- Login checks whether a pending token exists with a plain SELECT (no
-- procedure, so this needs a direct table grant unlike the two above).
GRANT SELECT ON dbo.EmailVerificationTokens TO petcare_admin_app;
GO

-- =========================================================
-- PetCare - User Avatar & Banner Media (Cloudinary URLs)
-- Incremental migration: safe to re-run on the existing live
-- PetCare database. Keeps dbo.Users and existing account
-- stored procedures completely untouched.
-- =========================================================
USE [PetCare];
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.UserMedia', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.UserMedia (
        user_id     INT NOT NULL PRIMARY KEY REFERENCES dbo.Users(user_id) ON DELETE CASCADE,
        avatar_url  NVARCHAR(500) NULL,
        banner_url  NVARCHAR(500) NULL,
        updated_at  DATETIME2 NOT NULL DEFAULT SYSDATETIME()
    );
END
GO

CREATE OR ALTER PROCEDURE dbo.GetUserMedia
    @user_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT user_id, avatar_url, banner_url, updated_at
    FROM dbo.UserMedia
    WHERE user_id = @user_id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.UpsertUserAvatar
    @user_id INT,
    @avatar_url NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE user_id = @user_id)
            THROW 51051, 'Account does not exist.', 1;

        IF EXISTS (SELECT 1 FROM dbo.UserMedia WHERE user_id = @user_id)
        BEGIN
            UPDATE dbo.UserMedia
            SET avatar_url = @avatar_url,
                updated_at = SYSDATETIME()
            WHERE user_id = @user_id;
        END
        ELSE
        BEGIN
            INSERT INTO dbo.UserMedia (user_id, avatar_url, updated_at)
            VALUES (@user_id, @avatar_url, SYSDATETIME());
        END
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.UpsertUserBanner
    @user_id INT,
    @banner_url NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE user_id = @user_id)
            THROW 51051, 'Account does not exist.', 1;

        IF EXISTS (SELECT 1 FROM dbo.UserMedia WHERE user_id = @user_id)
        BEGIN
            UPDATE dbo.UserMedia
            SET banner_url = @banner_url,
                updated_at = SYSDATETIME()
            WHERE user_id = @user_id;
        END
        ELSE
        BEGIN
            INSERT INTO dbo.UserMedia (user_id, banner_url, updated_at)
            VALUES (@user_id, @banner_url, SYSDATETIME());
        END
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

IF EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'petcare_admin_app')
BEGIN
    GRANT EXECUTE ON dbo.GetUserMedia TO petcare_admin_app;
    GRANT EXECUTE ON dbo.UpsertUserAvatar TO petcare_admin_app;
    GRANT EXECUTE ON dbo.UpsertUserBanner TO petcare_admin_app;
    GRANT SELECT ON dbo.UserMedia TO petcare_admin_app;
END
IF EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'petcare_booking_app')
BEGIN
    GRANT EXECUTE ON dbo.GetUserMedia TO petcare_booking_app;
    GRANT EXECUTE ON dbo.UpsertUserAvatar TO petcare_booking_app;
    GRANT EXECUTE ON dbo.UpsertUserBanner TO petcare_booking_app;
    GRANT SELECT ON dbo.UserMedia TO petcare_booking_app;
END
IF EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'petcare_backend')
BEGIN
    GRANT EXECUTE ON dbo.GetUserMedia TO petcare_backend;
    GRANT EXECUTE ON dbo.UpsertUserAvatar TO petcare_backend;
    GRANT EXECUTE ON dbo.UpsertUserBanner TO petcare_backend;
    GRANT SELECT ON dbo.UserMedia TO petcare_backend;
END
GO

-- Run after the standard PetCare install scripts, on a backup restored for testing first.
-- Run with the intended database selected. Existing procedures and Java use compatibility views.
-- Do not rerun the original install scripts on the migrated database.
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;

IF @@TRANCOUNT <> 0
    THROW 51170, 'Run this migration outside an existing transaction.', 1;
IF OBJECT_ID('dbo.UserTokens','U') IS NOT NULL
   AND OBJECT_ID('dbo.UserMedia','V') IS NOT NULL
   AND OBJECT_ID('dbo.BoardingDetails','V') IS NOT NULL
   AND OBJECT_ID('dbo.Reviews','V') IS NOT NULL
   AND OBJECT_ID('dbo.EmailVerificationTokens','V') IS NOT NULL
   AND OBJECT_ID('dbo.PasswordResetTokens','V') IS NOT NULL
   AND (SELECT COUNT(*) FROM sys.tables WHERE schema_id=SCHEMA_ID('dbo') AND name<>'sysdiagrams')=14
BEGIN
    PRINT 'PetCare already has 14 application tables.';
    RETURN;
END;

IF EXISTS (
    SELECT required.name FROM (VALUES ('Users'),('Pets'),('Services'),('Combos'),
        ('ComboServices'),('StaffSkills'),('Shifts'),('BusinessHours'),('Rooms'),
        ('Appointments'),('AppointmentServices'),('BoardingDetails'),('Payments'),
        ('Reviews'),('Notifications'),('UserMedia'),('EmailVerificationTokens'),('PasswordResetTokens'))
        required(name)
    WHERE OBJECT_ID('dbo.'+required.name,'U') IS NULL)
   OR (SELECT COUNT(*) FROM sys.tables WHERE schema_id=SCHEMA_ID('dbo') AND name<>'sysdiagrams')<>18
    THROW 51170, 'Expected the 18 PetCare application tables before migration.', 1;

BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.AcquirePetCareLock;

    -- Take exclusive locks on the source tables before copying their rows.
    DECLARE @locked_rows BIGINT;
    SELECT @locked_rows=COUNT_BIG(*) FROM dbo.BoardingDetails WITH (TABLOCKX,HOLDLOCK);
    SELECT @locked_rows=COUNT_BIG(*) FROM dbo.Reviews WITH (TABLOCKX,HOLDLOCK);
    SELECT @locked_rows=COUNT_BIG(*) FROM dbo.UserMedia WITH (TABLOCKX,HOLDLOCK);
    SELECT @locked_rows=COUNT_BIG(*) FROM dbo.EmailVerificationTokens WITH (TABLOCKX,HOLDLOCK);
    SELECT @locked_rows=COUNT_BIG(*) FROM dbo.PasswordResetTokens WITH (TABLOCKX,HOLDLOCK);

    ALTER TABLE dbo.Users ADD avatar_url NVARCHAR(500) NULL, banner_url NVARCHAR(500) NULL,
        media_updated_at DATETIME2 NULL;
    ALTER TABLE dbo.Appointments ADD room_id INT NULL REFERENCES dbo.Rooms(room_id),
        check_in_date DATE NULL, check_out_date DATE NULL,
        daily_rate_at_booking DECIMAL(10,2) NULL, actual_check_in DATETIME2 NULL,
        actual_check_out DATETIME2 NULL, review_id INT NULL, rating TINYINT NULL,
        review_comment NVARCHAR(1000) NULL, review_created_at DATETIME2 NULL;

    CREATE TABLE dbo.UserTokens (
        token_id BIGINT IDENTITY(1,1) PRIMARY KEY,
        purpose VARCHAR(18) NOT NULL CHECK (purpose IN ('EMAIL_VERIFICATION','PASSWORD_RESET')),
        user_id INT NOT NULL REFERENCES dbo.Users(user_id),
        token_hash CHAR(64) NOT NULL,
        expires_at DATETIME2 NOT NULL,
        used_at DATETIME2 NULL,
        created_at DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
        CONSTRAINT UQ_UserTokens_Purpose_Hash UNIQUE (purpose,token_hash)
    );
    CREATE INDEX IX_UserTokens_Purpose_User ON dbo.UserTokens(purpose,user_id);

    DECLARE @next_review_id BIGINT=(SELECT COALESCE(CONVERT(BIGINT,MAX(review_id)),0)+1 FROM dbo.Reviews);
    DECLARE @sequence_sql NVARCHAR(250)=N'CREATE SEQUENCE dbo.PetCareReviewId AS INT START WITH '
        + CONVERT(NVARCHAR(20),@next_review_id) + N' INCREMENT BY 1;';
    EXEC sys.sp_executesql @sequence_sql;

    -- Backfill without treating this schema change as a booking update.
    DISABLE TRIGGER dbo.TR_Appointments_Integrity ON dbo.Appointments;
    EXEC sys.sp_executesql N'
        UPDATE u SET avatar_url=m.avatar_url,banner_url=m.banner_url,media_updated_at=m.updated_at
        FROM dbo.Users u JOIN dbo.UserMedia m ON m.user_id=u.user_id;

        UPDATE a SET room_id=b.room_id,check_in_date=b.check_in_date,check_out_date=b.check_out_date,
            daily_rate_at_booking=b.daily_rate_at_booking,actual_check_in=b.actual_check_in,
            actual_check_out=b.actual_check_out
        FROM dbo.Appointments a JOIN dbo.BoardingDetails b ON b.appointment_id=a.appointment_id;

        UPDATE a SET review_id=r.review_id,rating=r.rating,review_comment=r.comment,review_created_at=r.created_at
        FROM dbo.Appointments a JOIN dbo.Reviews r ON r.appointment_id=a.appointment_id;
    ';
    ENABLE TRIGGER dbo.TR_Appointments_Integrity ON dbo.Appointments;

    INSERT dbo.UserTokens(purpose,user_id,token_hash,expires_at,used_at,created_at)
    SELECT 'EMAIL_VERIFICATION',user_id,token_hash,expires_at,used_at,created_at FROM dbo.EmailVerificationTokens
    UNION ALL
    SELECT 'PASSWORD_RESET',user_id,token_hash,expires_at,used_at,created_at FROM dbo.PasswordResetTokens;

    EXEC sys.sp_executesql N'
        ALTER TABLE dbo.Appointments ADD
            CONSTRAINT CK_Appointments_BoardingFields CHECK (
                (room_id IS NULL AND check_in_date IS NULL AND check_out_date IS NULL
                    AND daily_rate_at_booking IS NULL AND actual_check_in IS NULL AND actual_check_out IS NULL)
                OR (appointment_type=''BOARDING'' AND room_id IS NOT NULL AND check_in_date IS NOT NULL
                    AND check_out_date IS NOT NULL AND check_in_date<check_out_date
                    AND daily_rate_at_booking IS NOT NULL AND daily_rate_at_booking>=0
                    AND (actual_check_out IS NULL OR (actual_check_in IS NOT NULL AND actual_check_in<actual_check_out)))),
            CONSTRAINT CK_Appointments_ReviewFields CHECK (
                (review_id IS NULL AND rating IS NULL AND review_comment IS NULL AND review_created_at IS NULL)
                OR (review_id IS NOT NULL AND rating IS NOT NULL AND rating BETWEEN 1 AND 5
                    AND review_created_at IS NOT NULL AND status=''COMPLETED''));
        CREATE UNIQUE INDEX UX_Appointments_ReviewId ON dbo.Appointments(review_id) WHERE review_id IS NOT NULL;
        CREATE INDEX IX_Appointments_Boarding_Room_Date
            ON dbo.Appointments(room_id,check_in_date,check_out_date) WHERE room_id IS NOT NULL;
    ';

    -- Preserve existing object-level SELECT grants for the compatibility views.
    DECLARE @grants NVARCHAR(MAX);
    IF EXISTS (
        SELECT 1 FROM sys.database_permissions p
        WHERE p.class=1 AND p.major_id IN (OBJECT_ID('dbo.UserMedia'),OBJECT_ID('dbo.BoardingDetails'),
            OBJECT_ID('dbo.Reviews'),OBJECT_ID('dbo.EmailVerificationTokens'),OBJECT_ID('dbo.PasswordResetTokens'))
          AND (p.minor_id<>0 OR p.state<>'G' OR p.permission_name<>'SELECT'))
        THROW 51171, 'Review custom permissions on the five source tables before migration.', 1;
    SELECT @grants=STRING_AGG(CONVERT(NVARCHAR(MAX),
        N'GRANT SELECT ON dbo.'+QUOTENAME(OBJECT_NAME(p.major_id))+N' TO '+QUOTENAME(u.name)+N';'),NCHAR(10))
    FROM sys.database_permissions p JOIN sys.database_principals u ON u.principal_id=p.grantee_principal_id
    WHERE p.class=1 AND p.major_id IN (OBJECT_ID('dbo.UserMedia'),OBJECT_ID('dbo.BoardingDetails'),
        OBJECT_ID('dbo.Reviews'),OBJECT_ID('dbo.EmailVerificationTokens'),OBJECT_ID('dbo.PasswordResetTokens'));

    DROP TABLE dbo.UserMedia, dbo.BoardingDetails, dbo.Reviews, dbo.EmailVerificationTokens, dbo.PasswordResetTokens;

    EXEC sys.sp_executesql N'CREATE VIEW dbo.BoardingDetails AS
SELECT appointment_id, room_id, check_in_date, check_out_date, daily_rate_at_booking,
       actual_check_in, actual_check_out
FROM dbo.Appointments WHERE room_id IS NOT NULL;';

    EXEC sys.sp_executesql N'CREATE VIEW dbo.Reviews AS
SELECT review_id, appointment_id, customer_id, rating, review_comment AS comment,
       review_created_at AS created_at
FROM dbo.Appointments WHERE review_id IS NOT NULL;';

    EXEC sys.sp_executesql N'CREATE VIEW dbo.UserMedia AS
SELECT user_id, avatar_url, banner_url, media_updated_at AS updated_at
FROM dbo.Users WHERE media_updated_at IS NOT NULL;';

    EXEC sys.sp_executesql N'CREATE TRIGGER dbo.TR_BoardingDetails_Insert ON dbo.BoardingDetails INSTEAD OF INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i LEFT JOIN dbo.Appointments a ON a.appointment_id=i.appointment_id
               WHERE a.appointment_id IS NULL OR a.appointment_type<>''BOARDING'' OR a.status<>''DRAFT''
                  OR a.room_id IS NOT NULL OR i.room_id IS NULL)
       OR EXISTS (SELECT 1 FROM inserted GROUP BY appointment_id HAVING COUNT(*)>1)
        THROW 51025, ''Boarding details require a draft boarding appointment without a room.'', 1;
    UPDATE a SET room_id=i.room_id, check_in_date=i.check_in_date, check_out_date=i.check_out_date,
        daily_rate_at_booking=i.daily_rate_at_booking, actual_check_in=i.actual_check_in,
        actual_check_out=i.actual_check_out
    FROM dbo.Appointments a JOIN inserted i ON i.appointment_id=a.appointment_id;
END;';

    EXEC sys.sp_executesql N'CREATE TRIGGER dbo.TR_Appointments_BoardingQuote ON dbo.Appointments AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.appointment_id=i.appointment_id
               WHERE d.status<>''DRAFT'' AND EXISTS (
                   SELECT i.room_id,i.check_in_date,i.check_out_date,i.daily_rate_at_booking
                   EXCEPT
                   SELECT d.room_id,d.check_in_date,d.check_out_date,d.daily_rate_at_booking))
        THROW 51025, ''Published room, dates and rate cannot change.'', 1;
END;';

    EXEC sys.sp_executesql N'CREATE TRIGGER dbo.TR_Reviews_Insert ON dbo.Reviews INSTEAD OF INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i LEFT JOIN dbo.Appointments a ON a.appointment_id=i.appointment_id
               WHERE a.appointment_id IS NULL OR i.customer_id IS NULL OR i.customer_id<>a.customer_id
                  OR a.status<>''COMPLETED'' OR a.review_id IS NOT NULL OR i.rating IS NULL)
       OR EXISTS (SELECT 1 FROM inserted GROUP BY appointment_id HAVING COUNT(*)>1)
        THROW 51044, ''Only the appointment customer may review a completed appointment once.'', 1;
    UPDATE a SET review_id=NEXT VALUE FOR dbo.PetCareReviewId, rating=i.rating,
        review_comment=i.comment, review_created_at=COALESCE(i.created_at,SYSDATETIME())
    FROM dbo.Appointments a JOIN inserted i ON i.appointment_id=a.appointment_id
    WHERE a.review_id IS NULL;
    IF @@ROWCOUNT <> (SELECT COUNT(*) FROM inserted)
        THROW 51044, ''The appointment already has a review.'', 1;
END;';

    EXEC sys.sp_executesql N'CREATE TRIGGER dbo.TR_UserMedia_Insert ON dbo.UserMedia INSTEAD OF INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i LEFT JOIN dbo.Users u ON u.user_id=i.user_id
               WHERE u.user_id IS NULL OR u.media_updated_at IS NOT NULL)
       OR EXISTS (SELECT 1 FROM inserted GROUP BY user_id HAVING COUNT(*)>1)
        THROW 51051, ''Media requires an existing user without a media record.'', 1;
    UPDATE u SET avatar_url=i.avatar_url, banner_url=i.banner_url,
        media_updated_at=COALESCE(i.updated_at,SYSDATETIME())
    FROM dbo.Users u JOIN inserted i ON i.user_id=u.user_id
    WHERE u.media_updated_at IS NULL;
    IF @@ROWCOUNT <> (SELECT COUNT(*) FROM inserted)
        THROW 51051, ''The user already has a media record.'', 1;
END;';

    EXEC sys.sp_executesql N'CREATE VIEW dbo.EmailVerificationTokens AS
SELECT token_id, user_id, token_hash, expires_at, used_at, created_at
FROM dbo.UserTokens WHERE purpose=''EMAIL_VERIFICATION'';';

    EXEC sys.sp_executesql N'CREATE TRIGGER dbo.TR_EmailVerificationTokens_Insert ON dbo.EmailVerificationTokens INSTEAD OF INSERT AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.UserTokens(purpose,user_id,token_hash,expires_at,used_at,created_at)
    SELECT ''EMAIL_VERIFICATION'',user_id,token_hash,expires_at,used_at,COALESCE(created_at,SYSDATETIME())
    FROM inserted;
END;';

    EXEC sys.sp_executesql N'CREATE VIEW dbo.PasswordResetTokens AS
SELECT token_id, user_id, token_hash, expires_at, used_at, created_at
FROM dbo.UserTokens WHERE purpose=''PASSWORD_RESET'';';

    EXEC sys.sp_executesql N'CREATE TRIGGER dbo.TR_PasswordResetTokens_Insert ON dbo.PasswordResetTokens INSTEAD OF INSERT AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.UserTokens(purpose,user_id,token_hash,expires_at,used_at,created_at)
    SELECT ''PASSWORD_RESET'',user_id,token_hash,expires_at,used_at,COALESCE(created_at,SYSDATETIME())
    FROM inserted;
END;';

    IF @grants IS NOT NULL EXEC sys.sp_executesql @grants;
    EXEC sys.sp_executesql N'EXEC dbo.AssertPetCareIntegrity;';
    IF (SELECT COUNT(*) FROM sys.tables WHERE schema_id=SCHEMA_ID('dbo') AND name<>'sysdiagrams')<>14
        THROW 51172, 'Expected 14 application tables after migration.', 1;

    COMMIT;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK;
    THROW;
END CATCH;

SELECT name AS application_table FROM sys.tables
WHERE schema_id=SCHEMA_ID('dbo') AND name<>'sysdiagrams'
ORDER BY name;

GO
