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
