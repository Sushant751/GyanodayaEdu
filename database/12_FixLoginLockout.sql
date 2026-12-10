USE GyanodayaAcademy;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Fix lockout to store UTC timestamps matching DateTime.UtcNow and auto-expire cleanly
CREATE OR ALTER PROCEDURE dbo.sp_User_UpdateLoginResult
    @UserId bigint,
    @Succeeded bit,
    @MaxFailedAttempts int = 5
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF @Succeeded = 1
        BEGIN
            UPDATE dbo.Users
            SET FailedLoginCount = 0,
                IsLocked = 0,
                LockoutEnd = NULL,
                LastLoginAt = SYSDATETIME(),
                UpdatedAt = SYSDATETIME(),
                UpdatedBy = @UserId
            WHERE UserId = @UserId;
        END
        ELSE
        BEGIN
            UPDATE dbo.Users
            SET FailedLoginCount = CASE
                    WHEN IsLocked = 1 AND LockoutEnd IS NOT NULL AND LockoutEnd <= SYSUTCDATETIME() THEN 1
                    ELSE FailedLoginCount + 1
                END,
                IsLocked = CASE
                    WHEN IsLocked = 1 AND LockoutEnd IS NOT NULL AND LockoutEnd <= SYSUTCDATETIME() THEN 0
                    WHEN (CASE WHEN IsLocked = 1 AND LockoutEnd IS NOT NULL AND LockoutEnd <= SYSUTCDATETIME() THEN 1 ELSE FailedLoginCount + 1 END) >= @MaxFailedAttempts THEN 1
                    ELSE IsLocked
                END,
                LockoutEnd = CASE
                    WHEN IsLocked = 1 AND LockoutEnd IS NOT NULL AND LockoutEnd <= SYSUTCDATETIME() THEN NULL
                    WHEN FailedLoginCount + 1 >= @MaxFailedAttempts THEN DATEADD(MINUTE, 30, SYSUTCDATETIME())
                    ELSE LockoutEnd
                END,
                UpdatedAt = SYSDATETIME()
            WHERE UserId = @UserId;
        END;
        COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_User_GetAllForRbac
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        u.UserId,
        u.FullName,
        u.UserName,
        u.Email,
        u.BranchId,
        b.BranchName,
        u.IsActive,
        CAST(CASE WHEN u.IsLocked = 1 AND (u.LockoutEnd IS NULL OR u.LockoutEnd > SYSUTCDATETIME()) THEN 1 ELSE 0 END AS bit) AS IsLocked,
        COALESCE((
            SELECT STRING_AGG(CONVERT(nvarchar(20), ur.RoleId), N',')
            FROM dbo.UserRoles ur
            JOIN dbo.Roles r ON r.RoleId = ur.RoleId AND r.IsDeleted = 0
            WHERE ur.UserId = u.UserId AND ur.IsDeleted = 0
        ), N'') AS RoleIdsCsv,
        COALESCE((
            SELECT STRING_AGG(r.RoleName, N', ')
            FROM dbo.UserRoles ur
            JOIN dbo.Roles r ON r.RoleId = ur.RoleId AND r.IsDeleted = 0
            WHERE ur.UserId = u.UserId AND ur.IsDeleted = 0
        ), N'') AS RoleNamesCsv
    FROM dbo.Users u
    LEFT JOIN dbo.Branches b ON b.BranchId = u.BranchId
    WHERE u.IsDeleted = 0
    ORDER BY u.UserId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_User_Unlock
    @UserId bigint,
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Users
    SET IsLocked = 0,
        LockoutEnd = NULL,
        FailedLoginCount = 0,
        UpdatedAt = SYSDATETIME(),
        UpdatedBy = @ActorUserId
    WHERE UserId = @UserId AND IsDeleted = 0;

    IF @@ROWCOUNT = 0
        THROW 50007, 'User not found.', 1;

    INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId)
    VALUES(@ActorUserId, N'Unlock', N'User', CONVERT(nvarchar(100), @UserId));

    SELECT CAST(1 AS bit) AS Succeeded;
END;
GO

-- Clear lockout on superadmin
UPDATE dbo.Users
SET IsLocked = 0,
    LockoutEnd = NULL,
    FailedLoginCount = 0,
    UpdatedAt = SYSDATETIME()
WHERE UserName = N'superadmin' AND IsDeleted = 0;
GO
