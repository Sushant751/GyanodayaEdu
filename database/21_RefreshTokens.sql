USE GyanodayaAcademy;
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Auth_SaveRefreshToken
    @UserId bigint,
    @TokenHash nvarchar(128),
    @ExpiresAt datetime2,
    @IpAddress nvarchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.RefreshTokens(UserId, TokenHash, ExpiresAt, CreatedByIp)
    VALUES(@UserId, @TokenHash, @ExpiresAt, @IpAddress);
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Auth_RotateRefreshToken
    @TokenHash nvarchar(128),
    @NewTokenHash nvarchar(128),
    @NewExpiresAt datetime2,
    @IpAddress nvarchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRAN;

        DECLARE @RefreshTokenId bigint, @UserId bigint;
        SELECT TOP 1 @RefreshTokenId = rt.RefreshTokenId, @UserId = rt.UserId
        FROM dbo.RefreshTokens rt
        JOIN dbo.Users u ON u.UserId = rt.UserId
        WHERE rt.TokenHash = @TokenHash
          AND rt.RevokedAt IS NULL
          AND rt.ExpiresAt > SYSUTCDATETIME()
          AND u.IsActive = 1
          AND u.IsDeleted = 0;

        IF @RefreshTokenId IS NULL
        BEGIN
            COMMIT TRAN;
            RETURN;
        END;

        UPDATE dbo.RefreshTokens
        SET RevokedAt = SYSUTCDATETIME(),
            ReplacedByTokenHash = @NewTokenHash,
            RevokedByIp = @IpAddress
        WHERE RefreshTokenId = @RefreshTokenId;

        INSERT dbo.RefreshTokens(UserId, TokenHash, ExpiresAt, CreatedByIp)
        VALUES(@UserId, @NewTokenHash, @NewExpiresAt, @IpAddress);

        COMMIT TRAN;

        SELECT
            UserId, BranchId, FullName, Email, Phone, UserName, PasswordHash,
            IsActive, IsLocked, LockoutEnd, FailedLoginCount, LastLoginAt, IsDeleted
        FROM dbo.Users
        WHERE UserId = @UserId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Auth_RevokeRefreshToken
    @TokenHash nvarchar(128),
    @IpAddress nvarchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.RefreshTokens
    SET RevokedAt = SYSUTCDATETIME(),
        RevokedByIp = @IpAddress
    WHERE TokenHash = @TokenHash
      AND RevokedAt IS NULL;
END;
GO
