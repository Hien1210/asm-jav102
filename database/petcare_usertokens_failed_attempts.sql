-- Fixes a schema/procedure mismatch introduced by petcare_14_tables.sql (10/12/2026):
-- dbo.UserTokens (and the compatibility views dbo.EmailVerificationTokens /
-- dbo.PasswordResetTokens built on it) were created without the
-- `failed_attempts` column that dbo.ConsumeEmailVerificationOtp and
-- dbo.ConsumePasswordResetOtp (from petcare_email_otp.sql) still read and
-- write — every OTP consumption call fails with
-- "Invalid column name 'failed_attempts'" (SQL error 207), regardless of
-- whether the submitted code is correct. This blocks email verification and
-- password reset entirely. Safe to re-run.
SET NOCOUNT ON;
SET XACT_ABORT ON;
USE [PetCare];
GO

IF OBJECT_ID('dbo.UserTokens', 'U') IS NULL
    THROW 51180, 'dbo.UserTokens not found — run petcare_14_tables.sql first.', 1;
GO

IF COL_LENGTH('dbo.UserTokens', 'failed_attempts') IS NULL
    ALTER TABLE dbo.UserTokens ADD failed_attempts INT NOT NULL DEFAULT 0;
GO

CREATE OR ALTER VIEW dbo.EmailVerificationTokens AS
SELECT token_id, user_id, token_hash, expires_at, used_at, created_at, failed_attempts
FROM dbo.UserTokens WHERE purpose = 'EMAIL_VERIFICATION';
GO

CREATE OR ALTER VIEW dbo.PasswordResetTokens AS
SELECT token_id, user_id, token_hash, expires_at, used_at, created_at, failed_attempts
FROM dbo.UserTokens WHERE purpose = 'PASSWORD_RESET';
GO
