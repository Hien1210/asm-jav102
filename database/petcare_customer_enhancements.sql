-- =========================================================
-- PetCare - Customer Enhancements (Notifications Inbox,
-- Preferences, Review Edit/Delete & Rolling Staff Shifts)
-- Incremental & idempotent migration: safe to re-run.
-- Uses the Vietnamese table/column names from
-- petcare_rename_tables_vi.sql / petcare_rename_columns_vi.sql.
-- =========================================================
USE [PetCare];
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.NotificationStates', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.NotificationStates (
        ma_thong_bao INT NOT NULL PRIMARY KEY REFERENCES dbo.ThongBao(ma_thong_bao) ON DELETE CASCADE,
        ma_tai_khoan INT NOT NULL REFERENCES dbo.TaiKhoan(ma_tai_khoan),
        da_doc       BIT NOT NULL DEFAULT 0,
        da_ghim      BIT NOT NULL DEFAULT 0,
        da_xoa       BIT NOT NULL DEFAULT 0,
        doc_luc      DATETIME2 NULL,
        cap_nhat_luc DATETIME2 NOT NULL DEFAULT SYSDATETIME()
    );
    CREATE INDEX IX_NotificationStates_TaiKhoan ON dbo.NotificationStates(ma_tai_khoan, da_xoa, da_doc);
END
GO

IF OBJECT_ID('dbo.UserNotificationPrefs', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.UserNotificationPrefs (
        ma_tai_khoan          INT NOT NULL PRIMARY KEY REFERENCES dbo.TaiKhoan(ma_tai_khoan),
        thong_bao_dat_lich    BIT NOT NULL DEFAULT 1,
        thong_bao_nhac_lich   BIT NOT NULL DEFAULT 1,
        thong_bao_thanh_toan  BIT NOT NULL DEFAULT 1,
        thong_bao_danh_gia    BIT NOT NULL DEFAULT 1,
        canh_bao_email        BIT NOT NULL DEFAULT 0,
        cap_nhat_luc          DATETIME2 NOT NULL DEFAULT SYSDATETIME()
    );
END
GO

CREATE OR ALTER PROCEDURE dbo.SetNotificationReadState
    @notification_id INT,
    @user_id         INT,
    @is_read         BIT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.ThongBao WHERE ma_thong_bao = @notification_id AND ma_tai_khoan = @user_id)
        THROW 51070, 'Notification does not exist or does not belong to this user.', 1;

    MERGE dbo.NotificationStates AS tgt
    USING (SELECT @notification_id AS ma_thong_bao, @user_id AS ma_tai_khoan) AS src
    ON tgt.ma_thong_bao = src.ma_thong_bao
    WHEN MATCHED THEN
        UPDATE SET
            da_doc       = @is_read,
            doc_luc      = CASE WHEN @is_read = 1 THEN ISNULL(tgt.doc_luc, SYSDATETIME()) ELSE NULL END,
            cap_nhat_luc = SYSDATETIME()
    WHEN NOT MATCHED THEN
        INSERT (ma_thong_bao, ma_tai_khoan, da_doc, da_ghim, da_xoa, doc_luc, cap_nhat_luc)
        VALUES (@notification_id, @user_id, @is_read, 0, 0, CASE WHEN @is_read = 1 THEN SYSDATETIME() ELSE NULL END, SYSDATETIME());
END;
GO

CREATE OR ALTER PROCEDURE dbo.MarkAllUserNotificationsRead
    @user_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    MERGE dbo.NotificationStates AS tgt
    USING (
        SELECT ma_thong_bao, ma_tai_khoan
        FROM dbo.ThongBao
        WHERE ma_tai_khoan = @user_id
    ) AS src
    ON tgt.ma_thong_bao = src.ma_thong_bao
    WHEN MATCHED AND tgt.da_xoa = 0 AND tgt.da_doc = 0 THEN
        UPDATE SET da_doc = 1, doc_luc = SYSDATETIME(), cap_nhat_luc = SYSDATETIME()
    WHEN NOT MATCHED THEN
        INSERT (ma_thong_bao, ma_tai_khoan, da_doc, da_ghim, da_xoa, doc_luc, cap_nhat_luc)
        VALUES (src.ma_thong_bao, src.ma_tai_khoan, 1, 0, 0, SYSDATETIME(), SYSDATETIME());
END;
GO

CREATE OR ALTER PROCEDURE dbo.ToggleNotificationPin
    @notification_id INT,
    @user_id         INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.ThongBao WHERE ma_thong_bao = @notification_id AND ma_tai_khoan = @user_id)
        THROW 51070, 'Notification does not exist or does not belong to this user.', 1;

    MERGE dbo.NotificationStates AS tgt
    USING (SELECT @notification_id AS ma_thong_bao, @user_id AS ma_tai_khoan) AS src
    ON tgt.ma_thong_bao = src.ma_thong_bao
    WHEN MATCHED THEN
        UPDATE SET da_ghim = CASE WHEN tgt.da_ghim = 1 THEN 0 ELSE 1 END, cap_nhat_luc = SYSDATETIME()
    WHEN NOT MATCHED THEN
        INSERT (ma_thong_bao, ma_tai_khoan, da_doc, da_ghim, da_xoa, doc_luc, cap_nhat_luc)
        VALUES (@notification_id, @user_id, 0, 1, 0, NULL, SYSDATETIME());
END;
GO

CREATE OR ALTER PROCEDURE dbo.DismissUserNotification
    @notification_id INT,
    @user_id         INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.ThongBao WHERE ma_thong_bao = @notification_id AND ma_tai_khoan = @user_id)
        THROW 51070, 'Notification does not exist or does not belong to this user.', 1;

    MERGE dbo.NotificationStates AS tgt
    USING (SELECT @notification_id AS ma_thong_bao, @user_id AS ma_tai_khoan) AS src
    ON tgt.ma_thong_bao = src.ma_thong_bao
    WHEN MATCHED THEN
        UPDATE SET da_xoa = 1, da_ghim = 0, cap_nhat_luc = SYSDATETIME()
    WHEN NOT MATCHED THEN
        INSERT (ma_thong_bao, ma_tai_khoan, da_doc, da_ghim, da_xoa, doc_luc, cap_nhat_luc)
        VALUES (@notification_id, @user_id, 1, 0, 1, SYSDATETIME(), SYSDATETIME());
END;
GO

CREATE OR ALTER PROCEDURE dbo.ClearReadUserNotifications
    @user_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    UPDATE dbo.NotificationStates
    SET da_xoa = 1,
        cap_nhat_luc = SYSDATETIME()
    WHERE ma_tai_khoan = @user_id
      AND da_doc = 1
      AND da_ghim = 0
      AND da_xoa = 0;
END;
GO

CREATE OR ALTER PROCEDURE dbo.GetUserNotificationPrefs
    @user_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ma_tai_khoan AS user_id, thong_bao_dat_lich AS notify_booking, thong_bao_nhac_lich AS notify_reminder,
           thong_bao_thanh_toan AS notify_payment, thong_bao_danh_gia AS notify_review,
           canh_bao_email AS email_alerts, cap_nhat_luc AS updated_at
    FROM dbo.UserNotificationPrefs
    WHERE ma_tai_khoan = @user_id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.UpsertUserNotificationPrefs
    @user_id         INT,
    @notify_booking  BIT,
    @notify_reminder BIT,
    @notify_payment  BIT,
    @notify_review   BIT,
    @email_alerts    BIT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    MERGE dbo.UserNotificationPrefs AS tgt
    USING (SELECT @user_id AS ma_tai_khoan) AS src
    ON tgt.ma_tai_khoan = src.ma_tai_khoan
    WHEN MATCHED THEN
        UPDATE SET
            thong_bao_dat_lich   = @notify_booking,
            thong_bao_nhac_lich  = @notify_reminder,
            thong_bao_thanh_toan = @notify_payment,
            thong_bao_danh_gia   = @notify_review,
            canh_bao_email       = @email_alerts,
            cap_nhat_luc         = SYSDATETIME()
    WHEN NOT MATCHED THEN
        INSERT (ma_tai_khoan, thong_bao_dat_lich, thong_bao_nhac_lich, thong_bao_thanh_toan, thong_bao_danh_gia, canh_bao_email, cap_nhat_luc)
        VALUES (@user_id, @notify_booking, @notify_reminder, @notify_payment, @notify_review, @email_alerts, SYSDATETIME());
END;
GO

CREATE OR ALTER PROCEDURE dbo.UpdateCustomerReview
    @review_id   INT,
    @customer_id INT,
    @rating      TINYINT,
    @comment     NVARCHAR(1000) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF @rating < 1 OR @rating > 5
            THROW 51071, 'Rating must be between 1 and 5.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.Reviews WHERE ma_danh_gia = @review_id AND ma_khach_hang = @customer_id)
            THROW 51072, 'Review does not exist or does not belong to this customer.', 1;

        UPDATE dbo.Reviews
        SET diem_danh_gia = @rating,
            nhan_xet       = NULLIF(LTRIM(RTRIM(@comment)), N'')
        WHERE ma_danh_gia = @review_id AND ma_khach_hang = @customer_id;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.DeleteCustomerReview
    @review_id   INT,
    @customer_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.Reviews WHERE ma_danh_gia = @review_id AND ma_khach_hang = @customer_id)
            THROW 51072, 'Review does not exist or does not belong to this customer.', 1;

        DELETE FROM dbo.Reviews
        WHERE ma_danh_gia = @review_id AND ma_khach_hang = @customer_id;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.EnsureRollingStaffShifts
    @days_ahead INT = 60
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @today DATE = CAST(SYSDATETIME() AS DATE);
    IF EXISTS (SELECT 1 FROM dbo.CaLamViec WHERE ngay_lam_viec >= @today)
        RETURN;

    DECLARE @safeDays INT = CASE WHEN @days_ahead IS NULL OR @days_ahead < 7 THEN 30
                                 WHEN @days_ahead > 120 THEN 120
                                 ELSE @days_ahead END;
    DECLARE @staffId INT;
    DECLARE staff_cur CURSOR LOCAL FAST_FORWARD FOR
        SELECT ma_tai_khoan FROM dbo.TaiKhoan WHERE vai_tro = 'STAFF' AND dang_hoat_dong = 1;

    OPEN staff_cur;
    FETCH NEXT FROM staff_cur INTO @staffId;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        INSERT INTO dbo.KyNangNhanVien(ma_nhan_vien, ma_dich_vu)
        SELECT @staffId, s.ma_dich_vu
        FROM dbo.DichVu s
        WHERE s.dang_hoat_dong = 1 AND s.nhom_dich_vu <> 'BOARDING'
          AND NOT EXISTS (
              SELECT 1 FROM dbo.KyNangNhanVien sk
              WHERE sk.ma_nhan_vien = @staffId AND sk.ma_dich_vu = s.ma_dich_vu
          );

        DECLARE @offset INT = 0;
        WHILE @offset < @safeDays
        BEGIN
            DECLARE @wDate DATE = DATEADD(DAY, @offset, @today);
            IF NOT EXISTS (SELECT 1 FROM dbo.CaLamViec WHERE ma_nhan_vien = @staffId AND ngay_lam_viec = @wDate)
            BEGIN
                INSERT INTO dbo.CaLamViec(ma_nhan_vien, ngay_lam_viec, gio_bat_dau, gio_ket_thuc)
                VALUES (@staffId, @wDate, '08:00', '20:30');
            END;
            SET @offset = @offset + 1;
        END;

        FETCH NEXT FROM staff_cur INTO @staffId;
    END;
    CLOSE staff_cur;
    DEALLOCATE staff_cur;
END;
GO
