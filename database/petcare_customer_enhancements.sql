-- =========================================================
-- PetCare - Customer Enhancements (Notifications Inbox,
-- Preferences, Review Edit/Delete & Rolling Staff Shifts)
-- Incremental & idempotent migration: safe to re-run.
-- =========================================================
USE [PetCare];
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.NotificationStates', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.NotificationStates (
        notification_id INT NOT NULL PRIMARY KEY REFERENCES dbo.Notifications(notification_id) ON DELETE CASCADE,
        user_id         INT NOT NULL REFERENCES dbo.Users(user_id),
        is_read         BIT NOT NULL DEFAULT 0,
        is_pinned       BIT NOT NULL DEFAULT 0,
        is_deleted      BIT NOT NULL DEFAULT 0,
        read_at         DATETIME2 NULL,
        updated_at      DATETIME2 NOT NULL DEFAULT SYSDATETIME()
    );
    CREATE INDEX IX_NotificationStates_UserId ON dbo.NotificationStates(user_id, is_deleted, is_read);
END
GO

IF OBJECT_ID('dbo.UserNotificationPrefs', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.UserNotificationPrefs (
        user_id         INT NOT NULL PRIMARY KEY REFERENCES dbo.Users(user_id),
        notify_booking  BIT NOT NULL DEFAULT 1,
        notify_reminder BIT NOT NULL DEFAULT 1,
        notify_payment  BIT NOT NULL DEFAULT 1,
        notify_review   BIT NOT NULL DEFAULT 1,
        email_alerts    BIT NOT NULL DEFAULT 0,
        updated_at      DATETIME2 NOT NULL DEFAULT SYSDATETIME()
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
    IF NOT EXISTS (SELECT 1 FROM dbo.Notifications WHERE notification_id = @notification_id AND user_id = @user_id)
        THROW 51070, 'Notification does not exist or does not belong to this user.', 1;

    MERGE dbo.NotificationStates AS tgt
    USING (SELECT @notification_id AS notification_id, @user_id AS user_id) AS src
    ON tgt.notification_id = src.notification_id
    WHEN MATCHED THEN
        UPDATE SET
            is_read    = @is_read,
            read_at    = CASE WHEN @is_read = 1 THEN ISNULL(tgt.read_at, SYSDATETIME()) ELSE NULL END,
            updated_at = SYSDATETIME()
    WHEN NOT MATCHED THEN
        INSERT (notification_id, user_id, is_read, is_pinned, is_deleted, read_at, updated_at)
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
        SELECT notification_id, user_id
        FROM dbo.Notifications
        WHERE user_id = @user_id
    ) AS src
    ON tgt.notification_id = src.notification_id
    WHEN MATCHED AND tgt.is_deleted = 0 AND tgt.is_read = 0 THEN
        UPDATE SET is_read = 1, read_at = SYSDATETIME(), updated_at = SYSDATETIME()
    WHEN NOT MATCHED THEN
        INSERT (notification_id, user_id, is_read, is_pinned, is_deleted, read_at, updated_at)
        VALUES (src.notification_id, src.user_id, 1, 0, 0, SYSDATETIME(), SYSDATETIME());
END;
GO

CREATE OR ALTER PROCEDURE dbo.ToggleNotificationPin
    @notification_id INT,
    @user_id         INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.Notifications WHERE notification_id = @notification_id AND user_id = @user_id)
        THROW 51070, 'Notification does not exist or does not belong to this user.', 1;

    MERGE dbo.NotificationStates AS tgt
    USING (SELECT @notification_id AS notification_id, @user_id AS user_id) AS src
    ON tgt.notification_id = src.notification_id
    WHEN MATCHED THEN
        UPDATE SET is_pinned = CASE WHEN tgt.is_pinned = 1 THEN 0 ELSE 1 END, updated_at = SYSDATETIME()
    WHEN NOT MATCHED THEN
        INSERT (notification_id, user_id, is_read, is_pinned, is_deleted, read_at, updated_at)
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
    IF NOT EXISTS (SELECT 1 FROM dbo.Notifications WHERE notification_id = @notification_id AND user_id = @user_id)
        THROW 51070, 'Notification does not exist or does not belong to this user.', 1;

    MERGE dbo.NotificationStates AS tgt
    USING (SELECT @notification_id AS notification_id, @user_id AS user_id) AS src
    ON tgt.notification_id = src.notification_id
    WHEN MATCHED THEN
        UPDATE SET is_deleted = 1, is_pinned = 0, updated_at = SYSDATETIME()
    WHEN NOT MATCHED THEN
        INSERT (notification_id, user_id, is_read, is_pinned, is_deleted, read_at, updated_at)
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
    SET is_deleted = 1,
        updated_at = SYSDATETIME()
    WHERE user_id = @user_id
      AND is_read = 1
      AND is_pinned = 0
      AND is_deleted = 0;
END;
GO

CREATE OR ALTER PROCEDURE dbo.GetUserNotificationPrefs
    @user_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT user_id, notify_booking, notify_reminder, notify_payment, notify_review, email_alerts, updated_at
    FROM dbo.UserNotificationPrefs
    WHERE user_id = @user_id;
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
    USING (SELECT @user_id AS user_id) AS src
    ON tgt.user_id = src.user_id
    WHEN MATCHED THEN
        UPDATE SET
            notify_booking  = @notify_booking,
            notify_reminder = @notify_reminder,
            notify_payment  = @notify_payment,
            notify_review   = @notify_review,
            email_alerts    = @email_alerts,
            updated_at      = SYSDATETIME()
    WHEN NOT MATCHED THEN
        INSERT (user_id, notify_booking, notify_reminder, notify_payment, notify_review, email_alerts, updated_at)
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
        IF NOT EXISTS (SELECT 1 FROM dbo.Reviews WHERE review_id = @review_id AND customer_id = @customer_id)
            THROW 51072, 'Review does not exist or does not belong to this customer.', 1;

        UPDATE dbo.Reviews
        SET rating  = @rating,
            comment = NULLIF(LTRIM(RTRIM(@comment)), N'')
        WHERE review_id = @review_id AND customer_id = @customer_id;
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
        IF NOT EXISTS (SELECT 1 FROM dbo.Reviews WHERE review_id = @review_id AND customer_id = @customer_id)
            THROW 51072, 'Review does not exist or does not belong to this customer.', 1;

        DELETE FROM dbo.Reviews
        WHERE review_id = @review_id AND customer_id = @customer_id;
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
    IF EXISTS (SELECT 1 FROM dbo.Shifts WHERE work_date >= @today)
        RETURN;

    DECLARE @safeDays INT = CASE WHEN @days_ahead IS NULL OR @days_ahead < 7 THEN 30
                                 WHEN @days_ahead > 120 THEN 120
                                 ELSE @days_ahead END;
    DECLARE @staffId INT;
    DECLARE staff_cur CURSOR LOCAL FAST_FORWARD FOR
        SELECT user_id FROM dbo.Users WHERE role = 'STAFF' AND is_active = 1;

    OPEN staff_cur;
    FETCH NEXT FROM staff_cur INTO @staffId;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        INSERT INTO dbo.StaffSkills(staff_id, service_id)
        SELECT @staffId, s.service_id
        FROM dbo.Services s
        WHERE s.is_active = 1 AND s.category <> 'BOARDING'
          AND NOT EXISTS (
              SELECT 1 FROM dbo.StaffSkills sk
              WHERE sk.staff_id = @staffId AND sk.service_id = s.service_id
          );

        DECLARE @offset INT = 0;
        WHILE @offset < @safeDays
        BEGIN
            DECLARE @wDate DATE = DATEADD(DAY, @offset, @today);
            IF NOT EXISTS (SELECT 1 FROM dbo.Shifts WHERE staff_id = @staffId AND work_date = @wDate)
            BEGIN
                INSERT INTO dbo.Shifts(staff_id, work_date, start_time, end_time)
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
