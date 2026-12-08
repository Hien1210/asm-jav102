-- Run once on PetCare as db_owner before deploying the OTP application.
-- Safe to re-run. Existing unconsumed link tokens can be replaced via resend.
USE [PetCare];
GO

IF COL_LENGTH('dbo.EmailVerificationTokens', 'failed_attempts') IS NULL
    ALTER TABLE dbo.EmailVerificationTokens ADD failed_attempts INT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.PasswordResetTokens', 'failed_attempts') IS NULL
    ALTER TABLE dbo.PasswordResetTokens ADD failed_attempts INT NOT NULL DEFAULT 0;
GO

CREATE OR ALTER PROCEDURE dbo.CreateEmailVerificationToken
    @user_id INT, @token_hash CHAR(64), @expires_at DATETIME2
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRANSACTION;
    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE user_id = @user_id)
    BEGIN
        ROLLBACK;
        THROW 51071, 'Account does not exist.', 1;
    END;
    IF EXISTS (SELECT 1 FROM dbo.EmailVerificationTokens WITH (UPDLOCK, HOLDLOCK)
               WHERE user_id = @user_id AND created_at > DATEADD(SECOND, -60, SYSDATETIME()))
    BEGIN
        ROLLBACK;
        THROW 51072, 'Please wait before requesting another code.', 1;
    END;
    DELETE FROM dbo.EmailVerificationTokens WHERE user_id = @user_id AND used_at IS NULL;
    INSERT INTO dbo.EmailVerificationTokens(user_id, token_hash, expires_at)
    VALUES (@user_id, @token_hash, @expires_at);
    COMMIT;
END;
GO

CREATE OR ALTER PROCEDURE dbo.CreatePasswordResetToken
    @user_id INT, @token_hash CHAR(64), @expires_at DATETIME2
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRANSACTION;
    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE user_id = @user_id AND is_active = 1)
    BEGIN
        ROLLBACK;
        THROW 51070, 'Account does not exist or is not active.', 1;
    END;
    IF EXISTS (SELECT 1 FROM dbo.PasswordResetTokens WITH (UPDLOCK, HOLDLOCK)
               WHERE user_id = @user_id AND created_at > DATEADD(SECOND, -60, SYSDATETIME()))
    BEGIN
        ROLLBACK;
        THROW 51072, 'Please wait before requesting another code.', 1;
    END;
    DELETE FROM dbo.PasswordResetTokens WHERE user_id = @user_id AND used_at IS NULL;
    INSERT INTO dbo.PasswordResetTokens(user_id, token_hash, expires_at)
    VALUES (@user_id, @token_hash, @expires_at);
    COMMIT;
END;
GO

CREATE OR ALTER PROCEDURE dbo.ConsumeEmailVerificationOtp
    @user_id INT, @token_hash CHAR(64), @matched BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @matched = 0;
    BEGIN TRANSACTION;
    DECLARE @token_id INT, @stored_hash CHAR(64), @attempts INT;
    SELECT TOP (1) @token_id = token_id, @stored_hash = token_hash, @attempts = failed_attempts
    FROM dbo.EmailVerificationTokens WITH (UPDLOCK, HOLDLOCK)
    WHERE user_id = @user_id AND used_at IS NULL
    ORDER BY created_at DESC, token_id DESC;
    IF @token_id IS NOT NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.EmailVerificationTokens
                   WHERE token_id = @token_id AND expires_at > SYSDATETIME())
           AND @attempts < 5
        BEGIN
            IF @stored_hash = @token_hash
            BEGIN
                UPDATE dbo.EmailVerificationTokens SET used_at = SYSDATETIME() WHERE token_id = @token_id;
                SET @matched = 1;
            END
            ELSE
                UPDATE dbo.EmailVerificationTokens
                SET failed_attempts = failed_attempts + 1
                WHERE token_id = @token_id;
        END;
    END;
    COMMIT;
END;
GO

CREATE OR ALTER PROCEDURE dbo.ConsumePasswordResetOtp
    @user_id INT, @token_hash CHAR(64), @matched BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @matched = 0;
    BEGIN TRANSACTION;
    DECLARE @token_id INT, @stored_hash CHAR(64), @attempts INT;
    SELECT TOP (1) @token_id = token_id, @stored_hash = token_hash, @attempts = failed_attempts
    FROM dbo.PasswordResetTokens WITH (UPDLOCK, HOLDLOCK)
    WHERE user_id = @user_id AND used_at IS NULL
    ORDER BY created_at DESC, token_id DESC;
    IF @token_id IS NOT NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.PasswordResetTokens
                   WHERE token_id = @token_id AND expires_at > SYSDATETIME())
           AND @attempts < 5
        BEGIN
            IF @stored_hash = @token_hash
            BEGIN
                UPDATE dbo.PasswordResetTokens SET used_at = SYSDATETIME() WHERE token_id = @token_id;
                SET @matched = 1;
            END
            ELSE
                UPDATE dbo.PasswordResetTokens
                SET failed_attempts = failed_attempts + 1
                WHERE token_id = @token_id;
        END;
    END;
    COMMIT;
END;
GO

GRANT EXECUTE ON dbo.ConsumeEmailVerificationOtp TO petcare_admin_app;
GRANT EXECUTE ON dbo.ConsumePasswordResetOtp TO petcare_admin_app;
GRANT EXECUTE ON dbo.CreateEmailVerificationToken TO petcare_admin_app;
GRANT EXECUTE ON dbo.CreatePasswordResetToken TO petcare_admin_app;
GRANT SELECT ON dbo.EmailVerificationTokens TO petcare_admin_app;
GO
