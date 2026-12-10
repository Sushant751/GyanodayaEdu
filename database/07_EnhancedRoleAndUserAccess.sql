USE GyanodayaAcademy;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Ensure all Super Admin permissions exist for every active page and core permission
DECLARE @SuperAdminRoleId bigint = (SELECT TOP 1 RoleId FROM dbo.Roles WHERE RoleName = N'Super Admin' AND IsDeleted = 0);
IF @SuperAdminRoleId IS NOT NULL
BEGIN
    INSERT dbo.RolePermissions(RoleId, PageId, PermissionId, IsGranted)
    SELECT @SuperAdminRoleId, pg.PageId, pm.PermissionId, 1
    FROM dbo.Pages pg
    CROSS JOIN dbo.Permissions pm
    WHERE pg.IsActive = 1 AND pg.IsDeleted = 0
      AND pm.IsDeleted = 0
      AND pm.PermissionName IN (N'View', N'Add', N'Edit', N'Delete')
      AND NOT EXISTS (
          SELECT 1 FROM dbo.RolePermissions rp
          WHERE rp.RoleId = @SuperAdminRoleId AND rp.PageId = pg.PageId AND rp.PermissionId = pm.PermissionId
      );
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Auth_GetUserRoles
    @UserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SELECT r.RoleId, r.RoleName, r.IsSystemRole
    FROM dbo.UserRoles ur
    JOIN dbo.Roles r ON r.RoleId = ur.RoleId
    WHERE ur.UserId = @UserId
      AND ur.IsDeleted = 0
      AND r.IsActive = 1
      AND r.IsDeleted = 0
    ORDER BY r.IsSystemRole DESC, r.RoleName;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Rbac_IsSuperAdmin
    @UserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CAST(CASE WHEN EXISTS (
        SELECT 1
        FROM dbo.UserRoles ur
        JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId
          AND ur.IsDeleted = 0
          AND r.IsActive = 1
          AND r.IsDeleted = 0
          AND r.RoleName = N'Super Admin'
    ) THEN 1 ELSE 0 END AS bit);
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Role_Create
    @RoleName nvarchar(100),
    @Description nvarchar(500) = NULL,
    @IsActive bit = 1,
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF EXISTS (SELECT 1 FROM dbo.Roles WHERE RoleName = @RoleName AND IsDeleted = 0)
            THROW 50001, 'A role with this name already exists.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Roles WHERE RoleName = @RoleName AND IsDeleted = 1)
        BEGIN
            DECLARE @ReactivatedId bigint;
            SELECT @ReactivatedId = RoleId FROM dbo.Roles WHERE RoleName = @RoleName;
            UPDATE dbo.Roles
            SET Description = @Description,
                IsActive = @IsActive,
                IsDeleted = 0,
                UpdatedAt = SYSDATETIME(),
                UpdatedBy = @ActorUserId
            WHERE RoleId = @ReactivatedId;

            INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, AfterJson)
            VALUES(@ActorUserId, N'Restore', N'Role', CONVERT(nvarchar(100), @ReactivatedId),
                   (SELECT @ReactivatedId AS RoleId, @RoleName AS RoleName, @Description AS Description, @IsActive AS IsActive FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));
            COMMIT TRAN;
            SELECT @ReactivatedId AS RoleId;
            RETURN;
        END;

        INSERT dbo.Roles(RoleName, Description, IsSystemRole, IsActive, CreatedBy)
        VALUES(@RoleName, @Description, 0, @IsActive, @ActorUserId);
        DECLARE @RoleId bigint = SCOPE_IDENTITY();

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, AfterJson)
        VALUES(@ActorUserId, N'Create', N'Role', CONVERT(nvarchar(100), @RoleId),
               (SELECT @RoleId AS RoleId, @RoleName AS RoleName, @Description AS Description, @IsActive AS IsActive FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));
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
    @Description nvarchar(500) = NULL,
    @IsActive bit,
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        DECLARE @ExistingIsSystem bit;
        DECLARE @ExistingName nvarchar(100);
        SELECT @ExistingIsSystem = IsSystemRole, @ExistingName = RoleName
        FROM dbo.Roles
        WHERE RoleId = @RoleId AND IsDeleted = 0;

        IF @ExistingName IS NULL
            THROW 50002, 'Role not found.', 1;

        IF @ExistingIsSystem = 1 AND (@RoleName <> @ExistingName OR @IsActive = 0)
            THROW 50005, 'System role name and active status cannot be disabled or renamed.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Roles WHERE RoleName = @RoleName AND RoleId <> @RoleId AND IsDeleted = 0)
            THROW 50001, 'A role with this name already exists.', 1;

        DECLARE @Before nvarchar(max) =
            (SELECT RoleId, RoleName, Description, IsActive FROM dbo.Roles WHERE RoleId = @RoleId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);

        UPDATE dbo.Roles
        SET RoleName = @RoleName,
            Description = @Description,
            IsActive = @IsActive,
            UpdatedAt = SYSDATETIME(),
            UpdatedBy = @ActorUserId
        WHERE RoleId = @RoleId;

        DECLARE @After nvarchar(max) =
            (SELECT RoleId, RoleName, Description, IsActive FROM dbo.Roles WHERE RoleId = @RoleId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);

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
            WHEN N'/students' THEN 2
            WHEN N'/registration' THEN 3
            WHEN N'/admissions' THEN 4
            WHEN N'/courses' THEN 5
            WHEN N'/attendance' THEN 6
            WHEN N'/fees' THEN 7
            WHEN N'/reports' THEN 8
            WHEN N'/admin/roles' THEN 9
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
            WHEN N'/students' THEN 2
            WHEN N'/registration' THEN 3
            WHEN N'/admissions' THEN 4
            WHEN N'/courses' THEN 5
            WHEN N'/attendance' THEN 6
            WHEN N'/fees' THEN 7
            WHEN N'/reports' THEN 8
            WHEN N'/admin/roles' THEN 9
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

CREATE OR ALTER PROCEDURE dbo.sp_Role_SavePagePermissions
    @RoleId bigint,
    @PermissionsJson nvarchar(max),
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        DECLARE @IsSystemRole bit;
        SELECT @IsSystemRole = IsSystemRole FROM dbo.Roles WHERE RoleId = @RoleId AND IsDeleted = 0;
        IF @IsSystemRole IS NULL
            THROW 50002, 'Role not found.', 1;

        DECLARE @RoleAdminPageId bigint = (SELECT TOP 1 PageId FROM dbo.Pages WHERE RoutePath = N'/admin/roles' AND IsDeleted = 0);

        DECLARE @Items TABLE (
            PageId bigint NOT NULL,
            PermissionId bigint NOT NULL,
            IsGranted bit NOT NULL
        );

        INSERT INTO @Items(PageId, PermissionId, IsGranted)
        SELECT
            j.PageId,
            j.PermissionId,
            CASE WHEN @IsSystemRole = 1 AND j.PageId = @RoleAdminPageId THEN 1 ELSE j.IsGranted END
        FROM OPENJSON(@PermissionsJson)
        WITH (
            PageId bigint '$.pageId',
            PermissionId bigint '$.permissionId',
            IsGranted bit '$.isGranted'
        ) j
        JOIN dbo.Pages pg ON pg.PageId = j.PageId AND pg.IsDeleted = 0
        JOIN dbo.Permissions pm ON pm.PermissionId = j.PermissionId AND pm.IsDeleted = 0;

        UPDATE rp
        SET rp.IsGranted = i.IsGranted,
            rp.UpdatedAt = SYSDATETIME(),
            rp.UpdatedBy = @ActorUserId
        FROM dbo.RolePermissions rp
        JOIN @Items i ON i.PageId = rp.PageId AND i.PermissionId = rp.PermissionId
        WHERE rp.RoleId = @RoleId;

        INSERT INTO dbo.RolePermissions(RoleId, PageId, PermissionId, IsGranted, CreatedBy)
        SELECT @RoleId, i.PageId, i.PermissionId, i.IsGranted, @ActorUserId
        FROM @Items i
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.RolePermissions rp
            WHERE rp.RoleId = @RoleId AND rp.PageId = i.PageId AND rp.PermissionId = i.PermissionId
        );

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, AfterJson)
        VALUES(@ActorUserId, N'UpdatePermissions', N'Role', CONVERT(nvarchar(100), @RoleId), @PermissionsJson);

        COMMIT TRAN;
        SELECT CAST(1 AS bit) AS Succeeded;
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

CREATE OR ALTER PROCEDURE dbo.sp_User_CreateForRbac
    @FullName nvarchar(150),
    @UserName nvarchar(100),
    @Email nvarchar(255) = NULL,
    @PasswordHash nvarchar(500),
    @BranchId bigint = NULL,
    @IsActive bit = 1,
    @RoleIdsJson nvarchar(max) = N'[]',
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF EXISTS (SELECT 1 FROM dbo.Users WHERE UserName = @UserName)
            THROW 50006, 'A user with this username already exists.', 1;

        IF @BranchId IS NULL
            SELECT TOP 1 @BranchId = BranchId FROM dbo.Branches WHERE IsActive = 1 AND IsDeleted = 0 ORDER BY BranchId;

        INSERT dbo.Users(BranchId, FullName, Email, UserName, PasswordHash, IsActive, CreatedBy)
        VALUES(@BranchId, @FullName, @Email, @UserName, @PasswordHash, @IsActive, @ActorUserId);
        DECLARE @NewUserId bigint = SCOPE_IDENTITY();

        INSERT dbo.UserRoles(UserId, RoleId, BranchId, IsDeleted, CreatedBy)
        SELECT DISTINCT @NewUserId, r.RoleId, NULL, 0, @ActorUserId
        FROM OPENJSON(@RoleIdsJson) WITH (RoleId bigint '$') j
        JOIN dbo.Roles r ON r.RoleId = j.RoleId AND r.IsDeleted = 0;

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, AfterJson)
        VALUES(@ActorUserId, N'Create', N'User', CONVERT(nvarchar(100), @NewUserId),
               (SELECT @NewUserId AS UserId, @UserName AS UserName, @FullName AS FullName, @BranchId AS BranchId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));

        COMMIT TRAN;
        SELECT @NewUserId AS UserId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_User_AssignRoles
    @UserId bigint,
    @RoleIdsJson nvarchar(max),
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserId = @UserId AND IsDeleted = 0)
            THROW 50007, 'User not found.', 1;

        DECLARE @SuperAdminRoleId bigint = (SELECT TOP 1 RoleId FROM dbo.Roles WHERE RoleName = N'Super Admin' AND IsDeleted = 0);

        DECLARE @SelectedRoles TABLE (RoleId bigint PRIMARY KEY);
        INSERT INTO @SelectedRoles(RoleId)
        SELECT DISTINCT r.RoleId
        FROM OPENJSON(@RoleIdsJson) WITH (RoleId bigint '$') j
        JOIN dbo.Roles r ON r.RoleId = j.RoleId AND r.IsDeleted = 0;

        IF @UserId = @ActorUserId AND @SuperAdminRoleId IS NOT NULL
           AND NOT EXISTS (SELECT 1 FROM @SelectedRoles WHERE RoleId = @SuperAdminRoleId)
            THROW 50008, 'You cannot remove the Super Admin role from your own account.', 1;

        UPDATE ur
        SET ur.IsDeleted = CASE WHEN sr.RoleId IS NOT NULL THEN 0 ELSE 1 END,
            ur.BranchId = NULL
        FROM dbo.UserRoles ur
        LEFT JOIN @SelectedRoles sr ON sr.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId;

        INSERT INTO dbo.UserRoles(UserId, RoleId, BranchId, IsDeleted, CreatedBy)
        SELECT @UserId, sr.RoleId, NULL, 0, @ActorUserId
        FROM @SelectedRoles sr
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.UserRoles ur
            WHERE ur.UserId = @UserId AND ur.RoleId = sr.RoleId
        );

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, AfterJson)
        VALUES(@ActorUserId, N'AssignRoles', N'User', CONVERT(nvarchar(100), @UserId), @RoleIdsJson);

        COMMIT TRAN;
        SELECT CAST(1 AS bit) AS Succeeded;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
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
            WHEN N'/students' THEN 2
            WHEN N'/registration' THEN 3
            WHEN N'/admissions' THEN 4
            WHEN N'/courses' THEN 5
            WHEN N'/attendance' THEN 6
            WHEN N'/fees' THEN 7
            WHEN N'/reports' THEN 8
            WHEN N'/admin/roles' THEN 9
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

CREATE OR ALTER PROCEDURE dbo.sp_User_SavePageOverrides
    @UserId bigint,
    @OverridesJson nvarchar(max),
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserId = @UserId AND IsDeleted = 0)
            THROW 50007, 'User not found.', 1;

        DECLARE @RoleAdminPageId bigint = (SELECT TOP 1 PageId FROM dbo.Pages WHERE RoutePath = N'/admin/roles' AND IsDeleted = 0);

        DECLARE @Items TABLE (
            PageId bigint NOT NULL,
            PermissionId bigint NOT NULL,
            AccessMode nvarchar(10) NOT NULL
        );

        INSERT INTO @Items(PageId, PermissionId, AccessMode)
        SELECT
            j.PageId,
            j.PermissionId,
            CASE
                WHEN @UserId = @ActorUserId AND j.PageId = @RoleAdminPageId AND j.AccessMode = N'Deny' THEN N'Inherit'
                WHEN j.AccessMode IN (N'Inherit', N'Allow', N'Deny') THEN j.AccessMode
                ELSE N'Inherit'
            END
        FROM OPENJSON(@OverridesJson)
        WITH (
            PageId bigint '$.pageId',
            PermissionId bigint '$.permissionId',
            AccessMode nvarchar(10) '$.accessMode'
        ) j
        JOIN dbo.Pages pg ON pg.PageId = j.PageId AND pg.IsDeleted = 0
        JOIN dbo.Permissions pm ON pm.PermissionId = j.PermissionId AND pm.IsDeleted = 0;

        -- Soft-delete all active overrides for the affected permissions first so there is never a stale duplicate
        UPDATE o
        SET o.IsDeleted = 1,
            o.UpdatedAt = SYSDATETIME(),
            o.UpdatedBy = @ActorUserId
        FROM dbo.UserPermissionOverrides o
        JOIN @Items i ON i.PageId = o.PageId AND i.PermissionId = o.PermissionId
        WHERE o.UserId = @UserId AND o.IsDeleted = 0;

        INSERT INTO dbo.UserPermissionOverrides(UserId, PageId, PermissionId, IsGranted, BranchId, IsDeleted, CreatedBy)
        SELECT
            @UserId,
            i.PageId,
            i.PermissionId,
            CASE WHEN i.AccessMode = N'Allow' THEN 1 ELSE 0 END,
            NULL,
            0,
            @ActorUserId
        FROM @Items i
        WHERE i.AccessMode IN (N'Allow', N'Deny');

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, AfterJson)
        VALUES(@ActorUserId, N'UpdateUserOverrides', N'User', CONVERT(nvarchar(100), @UserId), @OverridesJson);

        COMMIT TRAN;
        SELECT CAST(1 AS bit) AS Succeeded;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO
