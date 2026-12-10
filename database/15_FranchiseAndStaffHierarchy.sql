USE GyanodayaAcademy;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- 1. Register /users (Users & Staff) page in Administration
DECLARE @AdminModuleId bigint = (SELECT TOP 1 ModuleId FROM dbo.Modules WHERE ModuleName = N'Administration');
DECLARE @UsersPageId bigint;
DECLARE @SuperAdminRoleId bigint = (SELECT TOP 1 RoleId FROM dbo.Roles WHERE RoleName = N'Super Admin' AND IsDeleted = 0);
DECLARE @AdminRoleId bigint = (SELECT TOP 1 RoleId FROM dbo.Roles WHERE RoleName = N'Admin' AND IsDeleted = 0);
DECLARE @FranchiseOwnerRoleId bigint = (SELECT TOP 1 RoleId FROM dbo.Roles WHERE RoleName = N'Franchise Owner' AND IsDeleted = 0);
DECLARE @TeacherRoleId bigint = (SELECT TOP 1 RoleId FROM dbo.Roles WHERE RoleName = N'Teacher' AND IsDeleted = 0);
DECLARE @ReceptionistRoleId bigint = (SELECT TOP 1 RoleId FROM dbo.Roles WHERE RoleName = N'Receptionist' AND IsDeleted = 0);
DECLARE @UserRoleId bigint = (SELECT TOP 1 RoleId FROM dbo.Roles WHERE RoleName = N'User' AND IsDeleted = 0);

IF @AdminModuleId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Pages WHERE RoutePath = N'/users')
    INSERT dbo.Pages(ModuleId, PageName, RoutePath, Icon, SortOrder)
    VALUES(@AdminModuleId, N'Users & Staff', N'/users', N'users', 6);

SELECT @UsersPageId = PageId FROM dbo.Pages WHERE RoutePath = N'/users';

UPDATE dbo.Pages SET SortOrder = 1, IsActive = 1 WHERE RoutePath = N'/dashboard';
UPDATE dbo.Pages SET SortOrder = 2, IsActive = 1 WHERE RoutePath = N'/enquiries';
UPDATE dbo.Pages SET SortOrder = 3, IsActive = 1 WHERE RoutePath = N'/enquiries/view';
UPDATE dbo.Pages SET SortOrder = 4, IsActive = 1 WHERE RoutePath = N'/registration';
UPDATE dbo.Pages SET SortOrder = 5, IsActive = 1 WHERE RoutePath = N'/students';
UPDATE dbo.Pages SET SortOrder = 6, IsActive = 1 WHERE RoutePath = N'/masters';
UPDATE dbo.Pages SET SortOrder = 7, IsActive = 1 WHERE RoutePath = N'/users';
UPDATE dbo.Pages SET SortOrder = 8, IsActive = 1 WHERE RoutePath = N'/admin/roles';

-- Grant Super Admin full permissions on /users
IF @SuperAdminRoleId IS NOT NULL AND @UsersPageId IS NOT NULL
BEGIN
    INSERT dbo.RolePermissions(RoleId, PageId, PermissionId, IsGranted)
    SELECT @SuperAdminRoleId, @UsersPageId, pm.PermissionId, 1
    FROM dbo.Permissions pm
    WHERE pm.IsDeleted = 0
      AND NOT EXISTS (
          SELECT 1 FROM dbo.RolePermissions rp
          WHERE rp.RoleId = @SuperAdminRoleId AND rp.PageId = @UsersPageId AND rp.PermissionId = pm.PermissionId
      );
END;

-- Seed baseline default permissions for Admin if Admin has no RolePermissions yet
IF @AdminRoleId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions WHERE RoleId = @AdminRoleId)
BEGIN
    INSERT dbo.RolePermissions(RoleId, PageId, PermissionId, IsGranted)
    SELECT @AdminRoleId, pg.PageId, pm.PermissionId, 1
    FROM dbo.Pages pg
    JOIN dbo.Permissions pm ON pm.IsDeleted = 0
    WHERE pg.IsActive = 1 AND pg.IsDeleted = 0
      AND (
          (pg.RoutePath = N'/dashboard' AND pm.PermissionName = N'View')
          OR (pg.RoutePath = N'/enquiries' AND pm.PermissionName IN (N'View', N'Add', N'Edit', N'Delete'))
          OR (pg.RoutePath = N'/enquiries/view' AND pm.PermissionName IN (N'View', N'Edit', N'Delete'))
          OR (pg.RoutePath = N'/registration' AND pm.PermissionName IN (N'View', N'Add'))
          OR (pg.RoutePath = N'/students' AND pm.PermissionName = N'View')
          OR (pg.RoutePath = N'/masters' AND pm.PermissionName IN (N'View', N'Add', N'Edit'))
          OR (pg.RoutePath = N'/users' AND pm.PermissionName IN (N'View', N'Add', N'Edit'))
      );
END;

-- Seed baseline default permissions for Franchise Owner if Franchise Owner has no RolePermissions yet
IF @FranchiseOwnerRoleId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions WHERE RoleId = @FranchiseOwnerRoleId)
BEGIN
    INSERT dbo.RolePermissions(RoleId, PageId, PermissionId, IsGranted)
    SELECT @FranchiseOwnerRoleId, pg.PageId, pm.PermissionId, 1
    FROM dbo.Pages pg
    JOIN dbo.Permissions pm ON pm.IsDeleted = 0
    WHERE pg.IsActive = 1 AND pg.IsDeleted = 0
      AND (
          (pg.RoutePath = N'/dashboard' AND pm.PermissionName = N'View')
          OR (pg.RoutePath = N'/enquiries' AND pm.PermissionName IN (N'View', N'Add', N'Edit', N'Delete'))
          OR (pg.RoutePath = N'/enquiries/view' AND pm.PermissionName IN (N'View', N'Edit', N'Delete'))
          OR (pg.RoutePath = N'/registration' AND pm.PermissionName IN (N'View', N'Add'))
          OR (pg.RoutePath = N'/students' AND pm.PermissionName = N'View')
          OR (pg.RoutePath = N'/users' AND pm.PermissionName IN (N'View', N'Add', N'Edit'))
      );
END;

-- Seed baseline defaults for Receptionist, Teacher, User if they have no RolePermissions yet
IF @ReceptionistRoleId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions WHERE RoleId = @ReceptionistRoleId)
BEGIN
    INSERT dbo.RolePermissions(RoleId, PageId, PermissionId, IsGranted)
    SELECT @ReceptionistRoleId, pg.PageId, pm.PermissionId, 1
    FROM dbo.Pages pg
    JOIN dbo.Permissions pm ON pm.IsDeleted = 0
    WHERE pg.IsActive = 1 AND pg.IsDeleted = 0
      AND (
          (pg.RoutePath = N'/dashboard' AND pm.PermissionName = N'View')
          OR (pg.RoutePath = N'/enquiries' AND pm.PermissionName IN (N'View', N'Add'))
          OR (pg.RoutePath = N'/enquiries/view' AND pm.PermissionName IN (N'View', N'Edit'))
          OR (pg.RoutePath = N'/registration' AND pm.PermissionName IN (N'View', N'Add'))
          OR (pg.RoutePath = N'/students' AND pm.PermissionName = N'View')
      );
END;

IF @TeacherRoleId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions WHERE RoleId = @TeacherRoleId)
BEGIN
    INSERT dbo.RolePermissions(RoleId, PageId, PermissionId, IsGranted)
    SELECT @TeacherRoleId, pg.PageId, pm.PermissionId, 1
    FROM dbo.Pages pg
    JOIN dbo.Permissions pm ON pm.IsDeleted = 0
    WHERE pg.IsActive = 1 AND pg.IsDeleted = 0
      AND pg.RoutePath IN (N'/dashboard', N'/students')
      AND pm.PermissionName = N'View';
END;

IF @UserRoleId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions WHERE RoleId = @UserRoleId)
BEGIN
    INSERT dbo.RolePermissions(RoleId, PageId, PermissionId, IsGranted)
    SELECT @UserRoleId, pg.PageId, pm.PermissionId, 1
    FROM dbo.Pages pg
    JOIN dbo.Permissions pm ON pm.IsDeleted = 0
    WHERE pg.IsActive = 1 AND pg.IsDeleted = 0
      AND pg.RoutePath = N'/dashboard'
      AND pm.PermissionName = N'View';
END;
GO

-- 2. Update RBAC page ordering procedures to include /users
CREATE OR ALTER PROCEDURE dbo.sp_Rbac_GetPagesAndPermissions
AS
BEGIN
    SET NOCOUNT ON;
    SELECT p.PageId, m.ModuleName, p.PageName, p.RoutePath
    FROM dbo.Pages p
    JOIN dbo.Modules m ON m.ModuleId = p.ModuleId
    WHERE p.IsActive = 1 AND p.IsDeleted = 0
      AND m.IsActive = 1 AND m.IsDeleted = 0
    ORDER BY
        CASE p.RoutePath
            WHEN N'/dashboard' THEN 1
            WHEN N'/enquiries' THEN 2
            WHEN N'/enquiries/view' THEN 3
            WHEN N'/registration' THEN 4
            WHEN N'/students' THEN 5
            WHEN N'/masters' THEN 6
            WHEN N'/users' THEN 7
            WHEN N'/admin/roles' THEN 8
            ELSE 99
        END,
        m.SortOrder, p.SortOrder, p.PageId;

    SELECT PermissionId, PermissionName
    FROM dbo.Permissions
    WHERE IsDeleted = 0
      AND PermissionName IN (N'View', N'Add', N'Edit', N'Delete')
    ORDER BY
        CASE PermissionName
            WHEN N'View' THEN 1
            WHEN N'Add' THEN 2
            WHEN N'Edit' THEN 3
            WHEN N'Delete' THEN 4
            ELSE 99
        END;

    SELECT BranchId, BranchName, BranchCode
    FROM dbo.Branches
    WHERE IsActive = 1 AND IsDeleted = 0
    ORDER BY BranchName;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Role_GetPagePermissions
    @RoleId bigint
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE RoleId = @RoleId AND IsDeleted = 0)
        THROW 50002, 'Role not found.', 1;

    SELECT
        pg.PageId,
        m.ModuleName,
        pg.PageName,
        pg.RoutePath,
        pm.PermissionId,
        pm.PermissionName,
        CAST(COALESCE(rp.IsGranted, 0) AS bit) AS IsGranted
    FROM dbo.Pages pg
    JOIN dbo.Modules m ON m.ModuleId = pg.ModuleId AND m.IsActive = 1 AND m.IsDeleted = 0
    CROSS JOIN dbo.Permissions pm
    LEFT JOIN dbo.RolePermissions rp
        ON rp.RoleId = @RoleId AND rp.PageId = pg.PageId AND rp.PermissionId = pm.PermissionId
    WHERE pg.IsActive = 1 AND pg.IsDeleted = 0
      AND pm.IsDeleted = 0
      AND pm.PermissionName IN (N'View', N'Add', N'Edit', N'Delete')
    ORDER BY
        CASE pg.RoutePath
            WHEN N'/dashboard' THEN 1
            WHEN N'/enquiries' THEN 2
            WHEN N'/enquiries/view' THEN 3
            WHEN N'/registration' THEN 4
            WHEN N'/students' THEN 5
            WHEN N'/masters' THEN 6
            WHEN N'/users' THEN 7
            WHEN N'/admin/roles' THEN 8
            ELSE 99
        END,
        CASE pm.PermissionName
            WHEN N'View' THEN 1
            WHEN N'Add' THEN 2
            WHEN N'Edit' THEN 3
            WHEN N'Delete' THEN 4
            ELSE 99
        END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_User_GetPageAccess
    @UserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @BranchId bigint;
    SELECT @BranchId = BranchId FROM dbo.Users WHERE UserId = @UserId AND IsDeleted = 0;
    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserId = @UserId AND IsDeleted = 0)
        THROW 50007, 'User not found.', 1;

    ;WITH RoleGrants AS (
        SELECT DISTINCT rp.PageId, rp.PermissionId
        FROM dbo.UserRoles ur
        JOIN dbo.Roles r ON r.RoleId = ur.RoleId AND r.IsActive = 1 AND r.IsDeleted = 0
        JOIN dbo.RolePermissions rp ON rp.RoleId = r.RoleId AND rp.IsGranted = 1
        WHERE ur.UserId = @UserId
          AND ur.IsDeleted = 0
          AND (ur.BranchId = @BranchId OR ur.BranchId IS NULL)
    ),
    LatestOverride AS (
        SELECT
            o.PageId,
            o.PermissionId,
            o.IsGranted,
            ROW_NUMBER() OVER (PARTITION BY o.PageId, o.PermissionId ORDER BY COALESCE(o.UpdatedAt, o.CreatedAt) DESC, o.OverrideId DESC) AS rn
        FROM dbo.UserPermissionOverrides o
        WHERE o.UserId = @UserId
          AND o.IsDeleted = 0
          AND (o.BranchId = @BranchId OR o.BranchId IS NULL)
    )
    SELECT
        pg.PageId,
        m.ModuleName,
        pg.PageName,
        pg.RoutePath,
        pm.PermissionId,
        pm.PermissionName,
        CAST(CASE WHEN rg.PageId IS NOT NULL THEN 1 ELSE 0 END AS bit) AS RoleGranted,
        CASE
            WHEN lo.PageId IS NULL THEN N'Inherit'
            WHEN lo.IsGranted = 1 THEN N'Allow'
            ELSE N'Deny'
        END AS AccessMode,
        CAST(CASE
            WHEN lo.PageId IS NOT NULL THEN lo.IsGranted
            WHEN rg.PageId IS NOT NULL THEN 1
            ELSE 0
        END AS bit) AS EffectiveGranted
    FROM dbo.Pages pg
    JOIN dbo.Modules m ON m.ModuleId = pg.ModuleId AND m.IsActive = 1 AND m.IsDeleted = 0
    CROSS JOIN dbo.Permissions pm
    LEFT JOIN RoleGrants rg ON rg.PageId = pg.PageId AND rg.PermissionId = pm.PermissionId
    LEFT JOIN LatestOverride lo ON lo.PageId = pg.PageId AND lo.PermissionId = pm.PermissionId AND lo.rn = 1
    WHERE pg.IsActive = 1 AND pg.IsDeleted = 0
      AND pm.IsDeleted = 0
      AND pm.PermissionName IN (N'View', N'Add', N'Edit', N'Delete')
    ORDER BY
        CASE pg.RoutePath
            WHEN N'/dashboard' THEN 1
            WHEN N'/enquiries' THEN 2
            WHEN N'/enquiries/view' THEN 3
            WHEN N'/registration' THEN 4
            WHEN N'/students' THEN 5
            WHEN N'/masters' THEN 6
            WHEN N'/users' THEN 7
            WHEN N'/admin/roles' THEN 8
            ELSE 99
        END,
        CASE pm.PermissionName
            WHEN N'View' THEN 1
            WHEN N'Add' THEN 2
            WHEN N'Edit' THEN 3
            WHEN N'Delete' THEN 4
            ELSE 99
        END;
END;
GO

-- 3. Toggle user Active/Inactive safely
CREATE OR ALTER PROCEDURE dbo.sp_User_SetActive
    @UserId bigint,
    @IsActive bit,
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    IF @UserId = @ActorUserId AND @IsActive = 0
        THROW 50008, 'You cannot deactivate your own account.', 1;

    UPDATE dbo.Users
    SET IsActive = @IsActive,
        UpdatedAt = SYSDATETIME(),
        UpdatedBy = @ActorUserId
    WHERE UserId = @UserId AND IsDeleted = 0;

    IF @@ROWCOUNT = 0
        THROW 50007, 'User not found.', 1;

    INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, AfterJson)
    VALUES(@ActorUserId, N'SetActive', N'User', CONVERT(nvarchar(100), @UserId),
           (SELECT @UserId AS UserId, @IsActive AS IsActive FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));

    SELECT CAST(1 AS bit) AS Succeeded;
END;
GO
