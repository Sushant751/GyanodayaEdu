USE GyanodayaAcademy;
GO
CREATE OR ALTER PROCEDURE dbo.sp_User_GetByLoginName
    @LoginName nvarchar(100)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SELECT TOP 1 UserId, BranchId, FullName, Email, Phone, UserName, PasswordHash,
                  IsActive, IsLocked, LockoutEnd, FailedLoginCount, LastLoginAt, IsDeleted
    FROM dbo.Users
    WHERE UserName = @LoginName AND IsDeleted = 0;
END;
GO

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
            SET FailedLoginCount=0, IsLocked=0, LockoutEnd=NULL, LastLoginAt=SYSDATETIME(),
                UpdatedAt=SYSDATETIME(), UpdatedBy=@UserId
            WHERE UserId=@UserId;
        END
        ELSE
        BEGIN
            UPDATE dbo.Users
            SET FailedLoginCount = FailedLoginCount + 1,
                IsLocked = CASE WHEN FailedLoginCount + 1 >= @MaxFailedAttempts THEN 1 ELSE IsLocked END,
                LockoutEnd = CASE WHEN FailedLoginCount + 1 >= @MaxFailedAttempts THEN DATEADD(MINUTE,30,SYSDATETIME()) ELSE LockoutEnd END,
                UpdatedAt=SYSDATETIME()
            WHERE UserId=@UserId;
        END;
        COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Rbac_GetUserPermissions
    @UserId bigint,
    @BranchId bigint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT DISTINCT p.PageId, m.ModuleName, p.PageName, p.RoutePath, pm.PermissionName
    FROM dbo.UserRoles ur
    JOIN dbo.Roles r ON r.RoleId=ur.RoleId AND r.IsActive=1 AND r.IsDeleted=0
    JOIN dbo.RolePermissions rp ON rp.RoleId=r.RoleId AND rp.IsGranted=1
    JOIN dbo.Pages p ON p.PageId=rp.PageId AND p.IsActive=1 AND p.IsDeleted=0
    JOIN dbo.Modules m ON m.ModuleId=p.ModuleId AND m.IsActive=1 AND m.IsDeleted=0
    JOIN dbo.Permissions pm ON pm.PermissionId=rp.PermissionId AND pm.IsDeleted=0
    LEFT JOIN dbo.UserPermissionOverrides o
      ON o.UserId=@UserId AND o.PageId=p.PageId AND o.PermissionId=pm.PermissionId
     AND o.IsDeleted=0 AND (o.BranchId=@BranchId OR o.BranchId IS NULL)
    WHERE ur.UserId=@UserId AND ur.IsDeleted=0
      AND (ur.BranchId=@BranchId OR ur.BranchId IS NULL)
      AND (o.OverrideId IS NULL OR o.IsGranted=1)

    UNION

    SELECT p.PageId, m.ModuleName, p.PageName, p.RoutePath, pm.PermissionName
    FROM dbo.UserPermissionOverrides o
    JOIN dbo.Pages p ON p.PageId=o.PageId AND p.IsActive=1 AND p.IsDeleted=0
    JOIN dbo.Modules m ON m.ModuleId=p.ModuleId AND m.IsActive=1 AND m.IsDeleted=0
    JOIN dbo.Permissions pm ON pm.PermissionId=o.PermissionId AND pm.IsDeleted=0
    WHERE o.UserId=@UserId AND o.IsGranted=1 AND o.IsDeleted=0
      AND (o.BranchId=@BranchId OR o.BranchId IS NULL);
END;
GO
