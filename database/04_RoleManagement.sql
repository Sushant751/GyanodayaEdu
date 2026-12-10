USE GyanodayaAcademy;
GO

DECLARE @ModuleId bigint;
DECLARE @PageId bigint;
DECLARE @SuperAdminRoleId bigint;

IF NOT EXISTS (SELECT 1 FROM dbo.Modules WHERE ModuleName=N'Administration')
    INSERT dbo.Modules(ModuleName, DisplayName, Icon, SortOrder)
    VALUES(N'Administration', N'Administration', N'settings', 0);

SELECT @ModuleId=ModuleId FROM dbo.Modules WHERE ModuleName=N'Administration';

IF NOT EXISTS (SELECT 1 FROM dbo.Pages WHERE RoutePath=N'/admin/roles')
    INSERT dbo.Pages(ModuleId, PageName, RoutePath, Icon, SortOrder)
    VALUES(@ModuleId, N'Role Management', N'/admin/roles', N'shield', 1);

SELECT @PageId=PageId FROM dbo.Pages WHERE RoutePath=N'/admin/roles';
SELECT @SuperAdminRoleId=RoleId FROM dbo.Roles WHERE RoleName=N'Super Admin' AND IsDeleted=0;

INSERT dbo.RolePermissions(RoleId, PageId, PermissionId, IsGranted)
SELECT @SuperAdminRoleId, @PageId, p.PermissionId, 1
FROM dbo.Permissions p
WHERE @SuperAdminRoleId IS NOT NULL
  AND NOT EXISTS (
      SELECT 1 FROM dbo.RolePermissions rp
      WHERE rp.RoleId=@SuperAdminRoleId AND rp.PageId=@PageId AND rp.PermissionId=p.PermissionId
  );
GO

CREATE OR ALTER PROCEDURE dbo.sp_Role_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT RoleId, RoleName, Description, IsSystemRole, IsActive, RowVersion
    FROM dbo.Roles
    WHERE IsDeleted=0
    ORDER BY IsSystemRole DESC, RoleName;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Role_Create
    @RoleName nvarchar(100),
    @Description nvarchar(500)=NULL,
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF EXISTS (SELECT 1 FROM dbo.Roles WHERE RoleName=@RoleName)
            THROW 50001, 'A role with this name already exists.', 1;

        INSERT dbo.Roles(RoleName, Description, IsSystemRole, IsActive, CreatedBy)
        VALUES(@RoleName, @Description, 0, 1, @ActorUserId);
        DECLARE @RoleId bigint = SCOPE_IDENTITY();

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, AfterJson)
        VALUES(@ActorUserId, N'Create', N'Role', CONVERT(nvarchar(100), @RoleId),
               (SELECT @RoleId AS RoleId, @RoleName AS RoleName, @Description AS Description FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));
        COMMIT TRAN;
        SELECT @RoleId AS RoleId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Role_Update
    @RoleId bigint,
    @RoleName nvarchar(100),
    @Description nvarchar(500)=NULL,
    @IsActive bit,
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE RoleId=@RoleId AND IsDeleted=0)
            THROW 50002, 'Role not found.', 1;
        IF EXISTS (SELECT 1 FROM dbo.Roles WHERE RoleName=@RoleName AND RoleId<>@RoleId)
            THROW 50001, 'A role with this name already exists.', 1;

        DECLARE @Before nvarchar(max) =
            (SELECT RoleId, RoleName, Description, IsActive FROM dbo.Roles WHERE RoleId=@RoleId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        UPDATE dbo.Roles
        SET RoleName=@RoleName, Description=@Description, IsActive=@IsActive,
            UpdatedAt=SYSDATETIME(), UpdatedBy=@ActorUserId
        WHERE RoleId=@RoleId;
        DECLARE @After nvarchar(max) =
            (SELECT RoleId, RoleName, Description, IsActive FROM dbo.Roles WHERE RoleId=@RoleId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, BeforeJson, AfterJson)
        VALUES(@ActorUserId, N'Update', N'Role', CONVERT(nvarchar(100), @RoleId), @Before, @After);
        COMMIT TRAN;
        SELECT CAST(1 AS bit) AS Succeeded;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Role_Delete
    @RoleId bigint,
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF EXISTS (SELECT 1 FROM dbo.Roles WHERE RoleId=@RoleId AND IsSystemRole=1)
            THROW 50003, 'System roles cannot be deleted.', 1;
        IF EXISTS (SELECT 1 FROM dbo.UserRoles WHERE RoleId=@RoleId AND IsDeleted=0)
            THROW 50004, 'Role is assigned to users and cannot be deleted.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE RoleId=@RoleId AND IsDeleted=0)
            THROW 50002, 'Role not found.', 1;

        UPDATE dbo.Roles SET IsDeleted=1, UpdatedAt=SYSDATETIME(), UpdatedBy=@ActorUserId WHERE RoleId=@RoleId;
        UPDATE dbo.RolePermissions SET IsGranted=0, UpdatedAt=SYSDATETIME(), UpdatedBy=@ActorUserId WHERE RoleId=@RoleId;
        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId)
        VALUES(@ActorUserId, N'SoftDelete', N'Role', CONVERT(nvarchar(100), @RoleId));
        COMMIT TRAN;
        SELECT CAST(1 AS bit) AS Succeeded;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Rbac_CheckUserPermission
    @UserId bigint,
    @BranchId bigint=NULL,
    @RoutePath nvarchar(300),
    @PermissionName nvarchar(30)
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1
        FROM dbo.UserPermissionOverrides o
        JOIN dbo.Pages p ON p.PageId=o.PageId
        JOIN dbo.Permissions pm ON pm.PermissionId=o.PermissionId
        WHERE o.UserId=@UserId AND p.RoutePath=@RoutePath AND pm.PermissionName=@PermissionName
          AND o.IsDeleted=0 AND o.IsGranted=0
          AND (o.BranchId=@BranchId OR o.BranchId IS NULL)
    )
    BEGIN
        SELECT CAST(0 AS bit);
        RETURN;
    END;

    SELECT CAST(CASE WHEN EXISTS (
        SELECT 1
        FROM dbo.UserRoles ur
        JOIN dbo.Roles r ON r.RoleId=ur.RoleId AND r.IsActive=1 AND r.IsDeleted=0
        JOIN dbo.RolePermissions rp ON rp.RoleId=r.RoleId AND rp.IsGranted=1
        JOIN dbo.Pages p ON p.PageId=rp.PageId AND p.IsActive=1 AND p.IsDeleted=0
        JOIN dbo.Permissions pm ON pm.PermissionId=rp.PermissionId AND pm.IsDeleted=0
        WHERE ur.UserId=@UserId AND ur.IsDeleted=0
          AND (ur.BranchId=@BranchId OR ur.BranchId IS NULL)
          AND p.RoutePath=@RoutePath AND pm.PermissionName=@PermissionName
    ) OR EXISTS (
        SELECT 1
        FROM dbo.UserPermissionOverrides o
        JOIN dbo.Pages p ON p.PageId=o.PageId
        JOIN dbo.Permissions pm ON pm.PermissionId=o.PermissionId
        WHERE o.UserId=@UserId AND p.RoutePath=@RoutePath AND pm.PermissionName=@PermissionName
          AND o.IsDeleted=0 AND o.IsGranted=1
          AND (o.BranchId=@BranchId OR o.BranchId IS NULL)
    ) THEN 1 ELSE 0 END AS bit);
END;
GO
