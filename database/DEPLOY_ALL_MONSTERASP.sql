-- Combined Gyanodaya Academy deployment script for pre-created SQL Server databases (MonsterASP.NET / Azure SQL)
-- Generated: 2026-12-12 00:11:20
SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================================
-- SOURCE: 01_GyanodayaAcademy.sql
-- ============================================================================
/*
Gyanodaya Academy - SQL Server baseline
Target: SQL Server 2022+
This script is idempotent and creates the authentication, RBAC,
branch/franchise, academic, admission, and financial foundation.
*/
SET NOCOUNT ON;
GO
GO

CREATE TABLE dbo.Franchises (
    FranchiseId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
    FranchiseName nvarchar(150) NOT NULL,
    FranchiseCode nvarchar(30) NOT NULL UNIQUE,
    OwnerUserId bigint NULL,
    IsActive bit NOT NULL CONSTRAINT DF_Franchises_IsActive DEFAULT(1),
    IsDeleted bit NOT NULL CONSTRAINT DF_Franchises_IsDeleted DEFAULT(0),
    RowVersion rowversion NOT NULL,
    CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_Franchises_CreatedAt DEFAULT(sysdatetime()),
    CreatedBy bigint NULL,
    UpdatedAt datetime2(3) NULL,
    UpdatedBy bigint NULL
);

CREATE TABLE dbo.Branches (
    BranchId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
    FranchiseId bigint NULL,
    BranchName nvarchar(150) NOT NULL,
    BranchCode nvarchar(30) NOT NULL UNIQUE,
    Address nvarchar(500) NULL,
    City nvarchar(100) NULL,
    Phone nvarchar(30) NULL,
    Email nvarchar(255) NULL,
    IsActive bit NOT NULL CONSTRAINT DF_Branches_IsActive DEFAULT(1),
    IsDeleted bit NOT NULL CONSTRAINT DF_Branches_IsDeleted DEFAULT(0),
    RowVersion rowversion NOT NULL,
    CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_Branches_CreatedAt DEFAULT(sysdatetime()),
    CreatedBy bigint NULL,
    UpdatedAt datetime2(3) NULL,
    UpdatedBy bigint NULL,
    CONSTRAINT FK_Branches_Franchises FOREIGN KEY (FranchiseId) REFERENCES dbo.Franchises(FranchiseId)
);

CREATE TABLE dbo.Users (
    UserId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
    BranchId bigint NULL,
    FullName nvarchar(150) NOT NULL,
    Email nvarchar(255) NULL,
    Phone nvarchar(30) NULL,
    UserName nvarchar(100) NOT NULL UNIQUE,
    PasswordHash nvarchar(500) NOT NULL,
    IsActive bit NOT NULL CONSTRAINT DF_Users_IsActive DEFAULT(1),
    IsLocked bit NOT NULL CONSTRAINT DF_Users_IsLocked DEFAULT(0),
    LockoutEnd datetime2(3) NULL,
    FailedLoginCount int NOT NULL CONSTRAINT DF_Users_FailedLoginCount DEFAULT(0),
    LastLoginAt datetime2(3) NULL,
    IsDeleted bit NOT NULL CONSTRAINT DF_Users_IsDeleted DEFAULT(0),
    RowVersion rowversion NOT NULL,
    CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_Users_CreatedAt DEFAULT(sysdatetime()),
    CreatedBy bigint NULL,
    UpdatedAt datetime2(3) NULL,
    UpdatedBy bigint NULL,
    CONSTRAINT FK_Users_Branches FOREIGN KEY (BranchId) REFERENCES dbo.Branches(BranchId)
);
CREATE INDEX IX_Users_BranchId ON dbo.Users(BranchId);

CREATE TABLE dbo.Roles (
    RoleId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
    RoleName nvarchar(100) NOT NULL UNIQUE,
    Description nvarchar(500) NULL,
    IsSystemRole bit NOT NULL CONSTRAINT DF_Roles_IsSystemRole DEFAULT(0),
    IsActive bit NOT NULL CONSTRAINT DF_Roles_IsActive DEFAULT(1),
    IsDeleted bit NOT NULL CONSTRAINT DF_Roles_IsDeleted DEFAULT(0),
    RowVersion rowversion NOT NULL,
    CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_Roles_CreatedAt DEFAULT(sysdatetime()),
    CreatedBy bigint NULL,
    UpdatedAt datetime2(3) NULL,
    UpdatedBy bigint NULL
);

CREATE TABLE dbo.UserRoles (
    UserId bigint NOT NULL,
    RoleId bigint NOT NULL,
    BranchId bigint NULL,
    IsDeleted bit NOT NULL CONSTRAINT DF_UserRoles_IsDeleted DEFAULT(0),
    CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_UserRoles_CreatedAt DEFAULT(sysdatetime()),
    CreatedBy bigint NULL,
    CONSTRAINT PK_UserRoles PRIMARY KEY (UserId, RoleId),
    CONSTRAINT FK_UserRoles_Users FOREIGN KEY (UserId) REFERENCES dbo.Users(UserId),
    CONSTRAINT FK_UserRoles_Roles FOREIGN KEY (RoleId) REFERENCES dbo.Roles(RoleId),
    CONSTRAINT FK_UserRoles_Branches FOREIGN KEY (BranchId) REFERENCES dbo.Branches(BranchId)
);

CREATE TABLE dbo.Modules (
    ModuleId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
    ModuleName nvarchar(100) NOT NULL UNIQUE,
    DisplayName nvarchar(150) NOT NULL,
    Icon nvarchar(100) NULL,
    SortOrder int NOT NULL CONSTRAINT DF_Modules_SortOrder DEFAULT(0),
    IsActive bit NOT NULL CONSTRAINT DF_Modules_IsActive DEFAULT(1),
    IsDeleted bit NOT NULL CONSTRAINT DF_Modules_IsDeleted DEFAULT(0),
    RowVersion rowversion NOT NULL,
    CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_Modules_CreatedAt DEFAULT(sysdatetime()),
    CreatedBy bigint NULL,
    UpdatedAt datetime2(3) NULL,
    UpdatedBy bigint NULL
);

CREATE TABLE dbo.Pages (
    PageId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
    ModuleId bigint NOT NULL,
    PageName nvarchar(100) NOT NULL,
    RoutePath nvarchar(300) NOT NULL,
    Icon nvarchar(100) NULL,
    SortOrder int NOT NULL CONSTRAINT DF_Pages_SortOrder DEFAULT(0),
    IsActive bit NOT NULL CONSTRAINT DF_Pages_IsActive DEFAULT(1),
    IsDeleted bit NOT NULL CONSTRAINT DF_Pages_IsDeleted DEFAULT(0),
    RowVersion rowversion NOT NULL,
    CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_Pages_CreatedAt DEFAULT(sysdatetime()),
    CreatedBy bigint NULL,
    UpdatedAt datetime2(3) NULL,
    UpdatedBy bigint NULL,
    CONSTRAINT FK_Pages_Modules FOREIGN KEY (ModuleId) REFERENCES dbo.Modules(ModuleId),
    CONSTRAINT UQ_Pages_Route UNIQUE(ModuleId, RoutePath)
);

CREATE TABLE dbo.Permissions (
    PermissionId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
    PermissionName nvarchar(30) NOT NULL UNIQUE,
    IsDeleted bit NOT NULL CONSTRAINT DF_Permissions_IsDeleted DEFAULT(0),
    CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_Permissions_CreatedAt DEFAULT(sysdatetime())
);

CREATE TABLE dbo.RolePermissions (
    RoleId bigint NOT NULL,
    PageId bigint NOT NULL,
    PermissionId bigint NOT NULL,
    IsGranted bit NOT NULL CONSTRAINT DF_RolePermissions_IsGranted DEFAULT(1),
    RowVersion rowversion NOT NULL,
    CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_RolePermissions_CreatedAt DEFAULT(sysdatetime()),
    CreatedBy bigint NULL,
    UpdatedAt datetime2(3) NULL,
    UpdatedBy bigint NULL,
    CONSTRAINT PK_RolePermissions PRIMARY KEY (RoleId, PageId, PermissionId),
    CONSTRAINT FK_RP_Roles FOREIGN KEY (RoleId) REFERENCES dbo.Roles(RoleId),
    CONSTRAINT FK_RP_Pages FOREIGN KEY (PageId) REFERENCES dbo.Pages(PageId),
    CONSTRAINT FK_RP_Permissions FOREIGN KEY (PermissionId) REFERENCES dbo.Permissions(PermissionId)
);

CREATE TABLE dbo.UserPermissionOverrides (
    OverrideId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
    UserId bigint NOT NULL,
    PageId bigint NOT NULL,
    PermissionId bigint NOT NULL,
    IsGranted bit NOT NULL,
    BranchId bigint NULL,
    IsDeleted bit NOT NULL CONSTRAINT DF_UPO_IsDeleted DEFAULT(0),
    RowVersion rowversion NOT NULL,
    CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_UPO_CreatedAt DEFAULT(sysdatetime()),
    CreatedBy bigint NULL,
    UpdatedAt datetime2(3) NULL,
    UpdatedBy bigint NULL,
    CONSTRAINT FK_UPO_Users FOREIGN KEY (UserId) REFERENCES dbo.Users(UserId),
    CONSTRAINT FK_UPO_Pages FOREIGN KEY (PageId) REFERENCES dbo.Pages(PageId),
    CONSTRAINT FK_UPO_Permissions FOREIGN KEY (PermissionId) REFERENCES dbo.Permissions(PermissionId),
    CONSTRAINT FK_UPO_Branches FOREIGN KEY (BranchId) REFERENCES dbo.Branches(BranchId)
);

CREATE TABLE dbo.RefreshTokens (
    RefreshTokenId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
    UserId bigint NOT NULL,
    TokenHash nvarchar(128) NOT NULL UNIQUE,
    ExpiresAt datetime2(3) NOT NULL,
    RevokedAt datetime2(3) NULL,
    ReplacedByTokenHash nvarchar(128) NULL,
    CreatedByIp nvarchar(45) NULL,
    RevokedByIp nvarchar(45) NULL,
    CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_RT_CreatedAt DEFAULT(sysdatetime()),
    CONSTRAINT FK_RT_Users FOREIGN KEY (UserId) REFERENCES dbo.Users(UserId)
);

CREATE TABLE dbo.UserSessions (
    SessionId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
    UserId bigint NOT NULL,
    SessionTokenHash nvarchar(128) NOT NULL UNIQUE,
    IpAddress nvarchar(45) NULL,
    UserAgent nvarchar(500) NULL,
    ExpiresAt datetime2(3) NOT NULL,
    RevokedAt datetime2(3) NULL,
    CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_US_CreatedAt DEFAULT(sysdatetime()),
    CONSTRAINT FK_US_Users FOREIGN KEY (UserId) REFERENCES dbo.Users(UserId)
);

CREATE TABLE dbo.AuditLogs (
    AuditLogId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
    UserId bigint NULL,
    Action nvarchar(100) NOT NULL,
    EntityName nvarchar(100) NOT NULL,
    EntityId nvarchar(100) NULL,
    BranchId bigint NULL,
    BeforeJson nvarchar(max) NULL,
    AfterJson nvarchar(max) NULL,
    IpAddress nvarchar(45) NULL,
    UserAgent nvarchar(500) NULL,
    CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_Audit_CreatedAt DEFAULT(sysdatetime()),
    CONSTRAINT FK_Audit_Users FOREIGN KEY (UserId) REFERENCES dbo.Users(UserId),
    CONSTRAINT FK_Audit_Branches FOREIGN KEY (BranchId) REFERENCES dbo.Branches(BranchId)
);
CREATE INDEX IX_AuditLogs_CreatedAt ON dbo.AuditLogs(CreatedAt DESC);

CREATE TABLE dbo.Courses (
    CourseId bigint IDENTITY(1,1) PRIMARY KEY,
    BranchId bigint NULL,
    CourseName nvarchar(150) NOT NULL,
    CourseCode nvarchar(30) NOT NULL,
    DurationMonths int NULL,
    IsActive bit NOT NULL CONSTRAINT DF_Courses_IsActive DEFAULT(1),
    IsDeleted bit NOT NULL CONSTRAINT DF_Courses_IsDeleted DEFAULT(0),
    RowVersion rowversion NOT NULL,
    CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_Courses_CreatedAt DEFAULT(sysdatetime()),
    CreatedBy bigint NULL,
    UpdatedAt datetime2(3) NULL,
    UpdatedBy bigint NULL,
    CONSTRAINT UQ_Courses_Code UNIQUE(BranchId, CourseCode),
    CONSTRAINT FK_Courses_Branch FOREIGN KEY (BranchId) REFERENCES dbo.Branches(BranchId)
);

CREATE TABLE dbo.Students (
    StudentId bigint IDENTITY(1,1) PRIMARY KEY,
    BranchId bigint NOT NULL,
    AdmissionNumber nvarchar(50) NOT NULL UNIQUE,
    FullName nvarchar(150) NOT NULL,
    Email nvarchar(255) NULL,
    Phone nvarchar(30) NULL,
    DateOfBirth date NULL,
    IsActive bit NOT NULL CONSTRAINT DF_Students_IsActive DEFAULT(1),
    IsDeleted bit NOT NULL CONSTRAINT DF_Students_IsDeleted DEFAULT(0),
    RowVersion rowversion NOT NULL,
    CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_Students_CreatedAt DEFAULT(sysdatetime()),
    CreatedBy bigint NULL,
    UpdatedAt datetime2(3) NULL,
    UpdatedBy bigint NULL,
    CONSTRAINT FK_Students_Branch FOREIGN KEY (BranchId) REFERENCES dbo.Branches(BranchId)
);
CREATE INDEX IX_Students_Name ON dbo.Students(FullName);

CREATE TABLE dbo.FeeTransactions (
    FeeTransactionId bigint IDENTITY(1,1) PRIMARY KEY,
    StudentId bigint NOT NULL,
    BranchId bigint NOT NULL,
    TransactionReference nvarchar(100) NOT NULL UNIQUE,
    Amount decimal(18,2) NOT NULL CONSTRAINT CK_FeeAmount CHECK(Amount > 0),
    TransactionType nvarchar(20) NOT NULL,
    PaymentMode nvarchar(30) NOT NULL,
    Status nvarchar(20) NOT NULL CONSTRAINT DF_FeeStatus DEFAULT('Completed'),
    IdempotencyKey nvarchar(100) NOT NULL UNIQUE,
    IsDeleted bit NOT NULL CONSTRAINT DF_FT_IsDeleted DEFAULT(0),
    RowVersion rowversion NOT NULL,
    CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_FT_CreatedAt DEFAULT(sysdatetime()),
    CreatedBy bigint NULL,
    UpdatedAt datetime2(3) NULL,
    UpdatedBy bigint NULL,
    CONSTRAINT FK_FT_Student FOREIGN KEY (StudentId) REFERENCES dbo.Students(StudentId),
    CONSTRAINT FK_FT_Branch FOREIGN KEY (BranchId) REFERENCES dbo.Branches(BranchId)
);

INSERT dbo.Permissions(PermissionName)
VALUES ('View'),('Add'),('Edit'),('Delete'),('Approve'),('Reject'),('Export'),('Print'),('Download');

INSERT dbo.Roles(RoleName, Description, IsSystemRole)
VALUES
(N'Super Admin',N'Full head-office access',1),
(N'Admin',N'Branch administrator',0),
(N'Teacher',N'Teaching staff',0),
(N'Receptionist',N'Front-office staff',0),
(N'Franchise Owner',N'Assigned franchise access',0),
(N'User',N'Standard user',0);
GO
GO

-- ============================================================================
-- SOURCE: 02_LoginAndRbacProcedures.sql
-- ============================================================================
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
GO

-- ============================================================================
-- SOURCE: 03_SeedSuperAdmin.sql
-- ============================================================================
GO
-- Replace the hash below only when provisioning a real environment.
-- The password for this development seed is: ChangeMe!123
DECLARE @Hash nvarchar(500) =
N'AQAAAAIAAYagAAAAEIuF2kjGehCtKdoIYD6q6RavF97J3NLrS7OFf7TFpTxoZYGh8UeEKLSoxYa39wW3SQ==';

IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserName = N'superadmin')
BEGIN
    INSERT dbo.Users(FullName, UserName, Email, PasswordHash, IsActive, IsLocked)
    VALUES(N'Super Administrator', N'superadmin', N'admin@gyanodaya.local', @Hash, 1, 0);
END;

DECLARE @UserId bigint = (SELECT UserId FROM dbo.Users WHERE UserName=N'superadmin');
DECLARE @RoleId bigint = (SELECT RoleId FROM dbo.Roles WHERE RoleName=N'Super Admin');
IF NOT EXISTS (SELECT 1 FROM dbo.UserRoles WHERE UserId=@UserId AND RoleId=@RoleId)
    INSERT dbo.UserRoles(UserId, RoleId, BranchId, CreatedBy)
    VALUES(@UserId, @RoleId, NULL, @UserId);

INSERT dbo.Branches(BranchName, BranchCode, Address, IsActive)
SELECT N'Head Office', N'HO-001', N'Gyanodaya Academy Head Office', 1
WHERE NOT EXISTS (SELECT 1 FROM dbo.Branches WHERE BranchCode=N'HO-001');

UPDATE dbo.Users SET BranchId=(SELECT TOP 1 BranchId FROM dbo.Branches WHERE BranchCode=N'HO-001')
WHERE UserName=N'superadmin';
GO
GO

-- ============================================================================
-- SOURCE: 04_RoleManagement.sql
-- ============================================================================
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
GO

-- ============================================================================
-- SOURCE: 05_AcademicReadModels.sql
-- ============================================================================
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.Admissions', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Admissions (
        AdmissionId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        BranchId bigint NOT NULL,
        StudentId bigint NULL,
        CourseId bigint NULL,
        ApplicantName nvarchar(150) NOT NULL,
        Email nvarchar(255) NULL,
        Phone nvarchar(30) NULL,
        Status nvarchar(30) NOT NULL CONSTRAINT DF_Admissions_Status DEFAULT(N'Enquiry'),
        IsDeleted bit NOT NULL CONSTRAINT DF_Admissions_IsDeleted DEFAULT(0),
        RowVersion rowversion NOT NULL,
        CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_Admissions_CreatedAt DEFAULT(sysdatetime()),
        CreatedBy bigint NULL,
        UpdatedAt datetime2(3) NULL,
        UpdatedBy bigint NULL,
        CONSTRAINT FK_Admissions_Branches FOREIGN KEY (BranchId) REFERENCES dbo.Branches(BranchId),
        CONSTRAINT FK_Admissions_Students FOREIGN KEY (StudentId) REFERENCES dbo.Students(StudentId),
        CONSTRAINT FK_Admissions_Courses FOREIGN KEY (CourseId) REFERENCES dbo.Courses(CourseId)
    );
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.Admissions') AND name=N'IX_Admissions_Branch_Created')
    CREATE INDEX IX_Admissions_Branch_Created ON dbo.Admissions(BranchId, CreatedAt DESC);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.Admissions') AND name=N'IX_Admissions_Status')
    CREATE INDEX IX_Admissions_Status ON dbo.Admissions(Status) WHERE IsDeleted=0;
GO

DECLARE @AdminModuleId bigint;
DECLARE @AcademicModuleId bigint;
DECLARE @AdmissionsModuleId bigint;
DECLARE @SuperAdminRoleId bigint;

IF NOT EXISTS (SELECT 1 FROM dbo.Modules WHERE ModuleName=N'Academic')
    INSERT dbo.Modules(ModuleName, DisplayName, Icon, SortOrder) VALUES(N'Academic',N'Academic',N'book',2);
IF NOT EXISTS (SELECT 1 FROM dbo.Modules WHERE ModuleName=N'Admissions')
    INSERT dbo.Modules(ModuleName, DisplayName, Icon, SortOrder) VALUES(N'Admissions',N'Admissions',N'users',3);

SELECT @AdminModuleId=ModuleId FROM dbo.Modules WHERE ModuleName=N'Administration';
SELECT @AcademicModuleId=ModuleId FROM dbo.Modules WHERE ModuleName=N'Academic';
SELECT @AdmissionsModuleId=ModuleId FROM dbo.Modules WHERE ModuleName=N'Admissions';

IF NOT EXISTS (SELECT 1 FROM dbo.Pages WHERE RoutePath=N'/dashboard')
    INSERT dbo.Pages(ModuleId, PageName, RoutePath, SortOrder) VALUES(@AdminModuleId,N'Dashboard',N'/dashboard',0);
IF NOT EXISTS (SELECT 1 FROM dbo.Pages WHERE RoutePath=N'/students')
    INSERT dbo.Pages(ModuleId, PageName, RoutePath, SortOrder) VALUES(@AcademicModuleId,N'Students',N'/students',1);
IF NOT EXISTS (SELECT 1 FROM dbo.Pages WHERE RoutePath=N'/courses')
    INSERT dbo.Pages(ModuleId, PageName, RoutePath, SortOrder) VALUES(@AcademicModuleId,N'Courses',N'/courses',2);
IF NOT EXISTS (SELECT 1 FROM dbo.Pages WHERE RoutePath=N'/attendance')
    INSERT dbo.Pages(ModuleId, PageName, RoutePath, SortOrder) VALUES(@AcademicModuleId,N'Attendance',N'/attendance',3);
IF NOT EXISTS (SELECT 1 FROM dbo.Pages WHERE RoutePath=N'/admissions')
    INSERT dbo.Pages(ModuleId, PageName, RoutePath, SortOrder) VALUES(@AdmissionsModuleId,N'Admissions',N'/admissions',1);
IF NOT EXISTS (SELECT 1 FROM dbo.Pages WHERE RoutePath=N'/fees')
    INSERT dbo.Pages(ModuleId, PageName, RoutePath, SortOrder) VALUES(@AdminModuleId,N'Fees',N'/fees',4);
IF NOT EXISTS (SELECT 1 FROM dbo.Pages WHERE RoutePath=N'/reports')
    INSERT dbo.Pages(ModuleId, PageName, RoutePath, SortOrder) VALUES(@AdminModuleId,N'Reports',N'/reports',5);

SELECT @SuperAdminRoleId=RoleId FROM dbo.Roles WHERE RoleName=N'Super Admin' AND IsDeleted=0;
INSERT dbo.RolePermissions(RoleId, PageId, PermissionId, IsGranted)
SELECT @SuperAdminRoleId, pg.PageId, pm.PermissionId, 1
FROM dbo.Pages pg
CROSS JOIN dbo.Permissions pm
WHERE @SuperAdminRoleId IS NOT NULL
  AND pg.RoutePath IN (N'/dashboard',N'/students',N'/admissions',N'/courses',N'/attendance',N'/fees',N'/reports')
  AND NOT EXISTS (
      SELECT 1 FROM dbo.RolePermissions rp
      WHERE rp.RoleId=@SuperAdminRoleId AND rp.PageId=pg.PageId AND rp.PermissionId=pm.PermissionId
  );
GO

CREATE OR ALTER PROCEDURE dbo.sp_Dashboard_GetSummary
    @UserId bigint,
    @BranchId bigint=NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsSuperAdmin bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur
        JOIN dbo.Roles r ON r.RoleId=ur.RoleId
        WHERE ur.UserId=@UserId AND ur.IsDeleted=0 AND r.RoleName=N'Super Admin'
          AND r.IsActive=1 AND r.IsDeleted=0
    ) THEN 1 ELSE 0 END;

    SELECT
        (SELECT COUNT_BIG(*) FROM dbo.Students s
         WHERE s.IsDeleted=0 AND (@IsSuperAdmin=1 OR s.BranchId=@BranchId)) AS StudentCount,
        (SELECT COUNT_BIG(*) FROM dbo.Admissions a
         WHERE a.IsDeleted=0 AND (@IsSuperAdmin=1 OR a.BranchId=@BranchId)) AS AdmissionCount,
        (SELECT COUNT_BIG(*) FROM dbo.Admissions a
         WHERE a.IsDeleted=0 AND a.Status IN (N'Enquiry',N'Pending',N'Submitted')
           AND (@IsSuperAdmin=1 OR a.BranchId=@BranchId)) AS PendingAdmissions,
        (SELECT COUNT_BIG(*) FROM dbo.Courses c
         WHERE c.IsDeleted=0 AND c.IsActive=1
           AND (@IsSuperAdmin=1 OR c.BranchId=@BranchId OR c.BranchId IS NULL)) AS CourseCount,
        COALESCE((SELECT SUM(CASE WHEN ft.TransactionType=N'Refund' THEN -ft.Amount ELSE ft.Amount END)
         FROM dbo.FeeTransactions ft
         WHERE ft.IsDeleted=0 AND ft.Status=N'Completed' AND YEAR(ft.CreatedAt)=YEAR(SYSDATETIME())
           AND (@IsSuperAdmin=1 OR ft.BranchId=@BranchId)),0) AS FeeCollection;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Student_GetAll
    @UserId bigint,
    @BranchId bigint=NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsSuperAdmin bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId=ur.RoleId
        WHERE ur.UserId=@UserId AND ur.IsDeleted=0 AND r.RoleName=N'Super Admin' AND r.IsActive=1 AND r.IsDeleted=0
    ) THEN 1 ELSE 0 END;

    SELECT s.StudentId, s.AdmissionNumber, s.FullName, s.Email, s.Phone, s.DateOfBirth,
           s.IsActive, b.BranchName, s.CreatedAt
    FROM dbo.Students s
    JOIN dbo.Branches b ON b.BranchId=s.BranchId
    WHERE s.IsDeleted=0 AND (@IsSuperAdmin=1 OR s.BranchId=@BranchId)
    ORDER BY s.CreatedAt DESC, s.StudentId DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Admission_GetAll
    @UserId bigint,
    @BranchId bigint=NULL,
    @Take int=50
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsSuperAdmin bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId=ur.RoleId
        WHERE ur.UserId=@UserId AND ur.IsDeleted=0 AND r.RoleName=N'Super Admin' AND r.IsActive=1 AND r.IsDeleted=0
    ) THEN 1 ELSE 0 END;
    IF @Take < 1 OR @Take > 100 SET @Take=50;

    SELECT TOP (@Take) a.AdmissionId, a.ApplicantName, a.Email, a.Phone, a.Status,
           c.CourseName, b.BranchName, a.CreatedAt
    FROM dbo.Admissions a
    JOIN dbo.Branches b ON b.BranchId=a.BranchId
    LEFT JOIN dbo.Courses c ON c.CourseId=a.CourseId
    WHERE a.IsDeleted=0 AND (@IsSuperAdmin=1 OR a.BranchId=@BranchId)
    ORDER BY a.CreatedAt DESC, a.AdmissionId DESC;
END;
GO
GO

-- ============================================================================
-- SOURCE: 06_StudentRegistration.sql
-- ============================================================================
GO

IF OBJECT_ID(N'dbo.Batches', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Batches (
        BatchId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        CourseId bigint NOT NULL,
        BranchId bigint NULL,
        BatchName nvarchar(100) NOT NULL,
        IsActive bit NOT NULL CONSTRAINT DF_Batches_IsActive DEFAULT(1),
        IsDeleted bit NOT NULL CONSTRAINT DF_Batches_IsDeleted DEFAULT(0),
        CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_Batches_CreatedAt DEFAULT(sysdatetime()),
        CONSTRAINT FK_Batches_Courses FOREIGN KEY (CourseId) REFERENCES dbo.Courses(CourseId),
        CONSTRAINT FK_Batches_Branches FOREIGN KEY (BranchId) REFERENCES dbo.Branches(BranchId)
    );
END;
GO

IF COL_LENGTH(N'dbo.Students', N'Title') IS NULL
    ALTER TABLE dbo.Students ADD Title nvarchar(10) NULL;
IF COL_LENGTH(N'dbo.Students', N'Relationship') IS NULL
    ALTER TABLE dbo.Students ADD Relationship nvarchar(40) NULL;
IF COL_LENGTH(N'dbo.Students', N'FatherName') IS NULL
    ALTER TABLE dbo.Students ADD FatherName nvarchar(150) NULL;
IF COL_LENGTH(N'dbo.Students', N'MotherName') IS NULL
    ALTER TABLE dbo.Students ADD MotherName nvarchar(150) NULL;
IF COL_LENGTH(N'dbo.Students', N'Gender') IS NULL
    ALTER TABLE dbo.Students ADD Gender nvarchar(20) NULL;
IF COL_LENGTH(N'dbo.Students', N'GuardianPhone') IS NULL
    ALTER TABLE dbo.Students ADD GuardianPhone nvarchar(30) NULL;
IF COL_LENGTH(N'dbo.Students', N'ProtectedAadhaar') IS NULL
    ALTER TABLE dbo.Students ADD ProtectedAadhaar nvarchar(max) NULL;
IF COL_LENGTH(N'dbo.Students', N'LearningMode') IS NULL
    ALTER TABLE dbo.Students ADD LearningMode nvarchar(30) NULL;
IF COL_LENGTH(N'dbo.Students', N'HigherEducation') IS NULL
    ALTER TABLE dbo.Students ADD HigherEducation nvarchar(100) NULL;
IF COL_LENGTH(N'dbo.Students', N'Category') IS NULL
    ALTER TABLE dbo.Students ADD Category nvarchar(50) NULL;
IF COL_LENGTH(N'dbo.Students', N'Address') IS NULL
    ALTER TABLE dbo.Students ADD Address nvarchar(500) NULL;
IF COL_LENGTH(N'dbo.Students', N'State') IS NULL
    ALTER TABLE dbo.Students ADD State nvarchar(100) NULL;
IF COL_LENGTH(N'dbo.Students', N'District') IS NULL
    ALTER TABLE dbo.Students ADD District nvarchar(100) NULL;
IF COL_LENGTH(N'dbo.Students', N'PinCode') IS NULL
    ALTER TABLE dbo.Students ADD PinCode nvarchar(10) NULL;
IF COL_LENGTH(N'dbo.Students', N'SheetNo') IS NULL
    ALTER TABLE dbo.Students ADD SheetNo nvarchar(50) NULL;
IF COL_LENGTH(N'dbo.Students', N'RegisteredUnder') IS NULL
    ALTER TABLE dbo.Students ADD RegisteredUnder nvarchar(150) NULL;
IF COL_LENGTH(N'dbo.Students', N'PasswordHash') IS NULL
    ALTER TABLE dbo.Students ADD PasswordHash nvarchar(500) NULL;
IF COL_LENGTH(N'dbo.Students', N'CourseId') IS NULL
    ALTER TABLE dbo.Students ADD CourseId bigint NULL;
IF COL_LENGTH(N'dbo.Students', N'BatchId') IS NULL
    ALTER TABLE dbo.Students ADD BatchId bigint NULL;
IF COL_LENGTH(N'dbo.Students', N'CourseFee') IS NULL
    ALTER TABLE dbo.Students ADD CourseFee decimal(18,2) NULL;
IF COL_LENGTH(N'dbo.Students', N'AdmissionDate') IS NULL
    ALTER TABLE dbo.Students ADD AdmissionDate date NULL;
IF COL_LENGTH(N'dbo.Students', N'PhotoData') IS NULL
    ALTER TABLE dbo.Students ADD PhotoData varbinary(max) NULL, PhotoContentType nvarchar(100) NULL;
IF COL_LENGTH(N'dbo.Students', N'SignatureData') IS NULL
    ALTER TABLE dbo.Students ADD SignatureData varbinary(max) NULL, SignatureContentType nvarchar(100) NULL;
IF COL_LENGTH(N'dbo.Students', N'QualificationDocumentData') IS NULL
    ALTER TABLE dbo.Students ADD QualificationDocumentData varbinary(max) NULL, QualificationDocumentContentType nvarchar(100) NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name=N'FK_Students_Courses')
    ALTER TABLE dbo.Students ADD CONSTRAINT FK_Students_Courses FOREIGN KEY (CourseId) REFERENCES dbo.Courses(CourseId);
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name=N'FK_Students_Batches')
    ALTER TABLE dbo.Students ADD CONSTRAINT FK_Students_Batches FOREIGN KEY (BatchId) REFERENCES dbo.Batches(BatchId);
IF COL_LENGTH(N'dbo.Admissions', N'RegistrationFee') IS NULL
    ALTER TABLE dbo.Admissions ADD RegistrationFee decimal(18,2) NOT NULL CONSTRAINT DF_Admissions_RegistrationFee DEFAULT(0);
GO

IF NOT EXISTS (SELECT 1 FROM sys.sequences WHERE name=N'StudentRegistrationSequence')
    CREATE SEQUENCE dbo.StudentRegistrationSequence AS bigint START WITH 100001 INCREMENT BY 1;
GO

DECLARE @AdmissionModuleId bigint;
DECLARE @AcademicModuleId bigint;
DECLARE @SuperAdminRoleId bigint;
DECLARE @RegistrationPageId bigint;

SELECT @AdmissionModuleId=ModuleId FROM dbo.Modules WHERE ModuleName=N'Admissions';
IF NOT EXISTS (SELECT 1 FROM dbo.Modules WHERE ModuleName=N'Registration')
    INSERT dbo.Modules(ModuleName, DisplayName, Icon, SortOrder) VALUES(N'Registration',N'Registration',N'user-plus',1);
SELECT @AcademicModuleId=ModuleId FROM dbo.Modules WHERE ModuleName=N'Registration';

IF NOT EXISTS (SELECT 1 FROM dbo.Pages WHERE RoutePath=N'/registration')
    INSERT dbo.Pages(ModuleId, PageName, RoutePath, SortOrder) VALUES(@AcademicModuleId,N'Student Registration',N'/registration',1);
SELECT @RegistrationPageId=PageId FROM dbo.Pages WHERE RoutePath=N'/registration';
SELECT @SuperAdminRoleId=RoleId FROM dbo.Roles WHERE RoleName=N'Super Admin' AND IsDeleted=0;

INSERT dbo.RolePermissions(RoleId, PageId, PermissionId, IsGranted)
SELECT @SuperAdminRoleId, @RegistrationPageId, p.PermissionId, 1
FROM dbo.Permissions p
WHERE @SuperAdminRoleId IS NOT NULL AND @RegistrationPageId IS NOT NULL
  AND NOT EXISTS (
    SELECT 1 FROM dbo.RolePermissions rp
    WHERE rp.RoleId=@SuperAdminRoleId AND rp.PageId=@RegistrationPageId AND rp.PermissionId=p.PermissionId
  );
GO

CREATE OR ALTER PROCEDURE dbo.sp_Course_GetAvailableForRegistration
    @UserId bigint,
    @BranchId bigint=NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsSuperAdmin bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId=ur.RoleId
        WHERE ur.UserId=@UserId AND ur.IsDeleted=0 AND r.RoleName=N'Super Admin' AND r.IsActive=1 AND r.IsDeleted=0
    ) THEN 1 ELSE 0 END;
    SELECT CourseId, CourseName, CourseCode
    FROM dbo.Courses
    WHERE IsDeleted=0 AND IsActive=1 AND (@IsSuperAdmin=1 OR BranchId=@BranchId OR BranchId IS NULL)
    ORDER BY CourseName;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Batch_GetByCourse
    @CourseId bigint,
    @UserId bigint,
    @BranchId bigint=NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsSuperAdmin bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId=ur.RoleId
        WHERE ur.UserId=@UserId AND ur.IsDeleted=0 AND r.RoleName=N'Super Admin' AND r.IsActive=1 AND r.IsDeleted=0
    ) THEN 1 ELSE 0 END;
    SELECT BatchId, BatchName
    FROM dbo.Batches
    WHERE CourseId=@CourseId AND IsActive=1 AND IsDeleted=0
      AND (@IsSuperAdmin=1 OR BranchId=@BranchId OR BranchId IS NULL)
    ORDER BY BatchName;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Student_Register
    @BranchId bigint,
    @CreatedBy bigint,
    @CourseId bigint,
    @BatchId bigint=NULL,
    @Title nvarchar(10),
    @ApplicantName nvarchar(150),
    @Relationship nvarchar(40),
    @FatherName nvarchar(150),
    @MotherName nvarchar(150),
    @Gender nvarchar(20),
    @DateOfBirth date,
    @RegisteredUnder nvarchar(150),
    @PasswordHash nvarchar(500),
    @CourseFee decimal(18,2),
    @AdmissionDate date,
    @Email nvarchar(255),
    @Mobile nvarchar(30),
    @GuardianPhone nvarchar(30),
    @ProtectedAadhaar nvarchar(max),
    @LearningMode nvarchar(30),
    @HigherEducation nvarchar(100),
    @Category nvarchar(50),
    @QualificationDocumentData varbinary(max)=NULL,
    @QualificationDocumentContentType nvarchar(100)=NULL,
    @PhotoData varbinary(max)=NULL,
    @PhotoContentType nvarchar(100)=NULL,
    @SignatureData varbinary(max)=NULL,
    @SignatureContentType nvarchar(100)=NULL,
    @Address nvarchar(500),
    @State nvarchar(100),
    @District nvarchar(100),
    @PinCode nvarchar(10),
    @SheetNo nvarchar(50)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM dbo.Courses WHERE CourseId=@CourseId AND IsActive=1 AND IsDeleted=0
                       AND (BranchId=@BranchId OR BranchId IS NULL))
            THROW 50010, 'Selected course is unavailable for this branch.', 1;
        IF @BatchId IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.Batches WHERE BatchId=@BatchId AND CourseId=@CourseId AND IsActive=1 AND IsDeleted=0
              AND (BranchId=@BranchId OR BranchId IS NULL)
        )
            THROW 50011, 'Selected batch is unavailable for this course and branch.', 1;

        DECLARE @AdmissionNumber nvarchar(50) =
            N'GA-' + CONVERT(nvarchar(4), YEAR(SYSDATETIME())) + N'-' +
            RIGHT(N'000000' + CONVERT(nvarchar(20), NEXT VALUE FOR dbo.StudentRegistrationSequence), 6);
        INSERT dbo.Students(
            BranchId, AdmissionNumber, FullName, Email, Phone, DateOfBirth, IsActive,
            CreatedBy, Title, Relationship, FatherName, MotherName, Gender, GuardianPhone,
            ProtectedAadhaar, LearningMode, HigherEducation, Category, Address, State, District,
            PinCode, SheetNo, RegisteredUnder, PasswordHash, CourseId, BatchId, CourseFee,
            AdmissionDate, QualificationDocumentData, QualificationDocumentContentType,
            PhotoData, PhotoContentType, SignatureData, SignatureContentType
        )
        VALUES(
            @BranchId, @AdmissionNumber, @ApplicantName, @Email, @Mobile, @DateOfBirth, 1,
            @CreatedBy, @Title, @Relationship, @FatherName, @MotherName, @Gender, @GuardianPhone,
            @ProtectedAadhaar, @LearningMode, @HigherEducation, @Category, @Address, @State, @District,
            @PinCode, @SheetNo, @RegisteredUnder, @PasswordHash, @CourseId, @BatchId, @CourseFee,
            @AdmissionDate, @QualificationDocumentData, @QualificationDocumentContentType,
            @PhotoData, @PhotoContentType, @SignatureData, @SignatureContentType
        );
        DECLARE @StudentId bigint=SCOPE_IDENTITY();
        INSERT dbo.Admissions(BranchId, StudentId, CourseId, ApplicantName, Email, Phone, Status, CreatedBy, RegistrationFee)
        VALUES(@BranchId, @StudentId, @CourseId, @ApplicantName, @Email, @Mobile, N'Admitted', @CreatedBy, @CourseFee);
        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, BranchId, AfterJson)
        VALUES(@CreatedBy, N'Register', N'Student', CONVERT(nvarchar(100), @StudentId), @BranchId,
               (SELECT @StudentId AS StudentId, @AdmissionNumber AS AdmissionNumber, @CourseId AS CourseId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));
        COMMIT TRAN;
        SELECT @StudentId AS StudentId, @AdmissionNumber AS AdmissionNumber;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO
GO

-- ============================================================================
-- SOURCE: 07_EnhancedRoleAndUserAccess.sql
-- ============================================================================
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
GO

-- ============================================================================
-- SOURCE: 08_MastersAndRegistrationFix.sql
-- ============================================================================
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- 1. Master tables
IF OBJECT_ID(N'dbo.Countries', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Countries (
        CountryId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        CountryName nvarchar(100) NOT NULL UNIQUE,
        CountryCode nvarchar(10) NULL,
        IsDefault bit NOT NULL CONSTRAINT DF_Countries_IsDefault DEFAULT(0),
        IsActive bit NOT NULL CONSTRAINT DF_Countries_IsActive DEFAULT(1),
        IsDeleted bit NOT NULL CONSTRAINT DF_Countries_IsDeleted DEFAULT(0),
        CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_Countries_CreatedAt DEFAULT(sysdatetime()),
        CreatedBy bigint NULL,
        UpdatedAt datetime2(3) NULL,
        UpdatedBy bigint NULL
    );
END;
GO

IF OBJECT_ID(N'dbo.States', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.States (
        StateId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        CountryId bigint NOT NULL,
        StateName nvarchar(100) NOT NULL,
        StateCode nvarchar(15) NULL,
        IsActive bit NOT NULL CONSTRAINT DF_States_IsActive DEFAULT(1),
        IsDeleted bit NOT NULL CONSTRAINT DF_States_IsDeleted DEFAULT(0),
        CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_States_CreatedAt DEFAULT(sysdatetime()),
        CreatedBy bigint NULL,
        UpdatedAt datetime2(3) NULL,
        UpdatedBy bigint NULL,
        CONSTRAINT FK_States_Countries FOREIGN KEY (CountryId) REFERENCES dbo.Countries(CountryId),
        CONSTRAINT UQ_States_Country_Name UNIQUE (CountryId, StateName)
    );
END;
GO

IF OBJECT_ID(N'dbo.Districts', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Districts (
        DistrictId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        StateId bigint NOT NULL,
        DistrictName nvarchar(100) NOT NULL,
        IsActive bit NOT NULL CONSTRAINT DF_Districts_IsActive DEFAULT(1),
        IsDeleted bit NOT NULL CONSTRAINT DF_Districts_IsDeleted DEFAULT(0),
        CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_Districts_CreatedAt DEFAULT(sysdatetime()),
        CreatedBy bigint NULL,
        UpdatedAt datetime2(3) NULL,
        UpdatedBy bigint NULL,
        CONSTRAINT FK_Districts_States FOREIGN KEY (StateId) REFERENCES dbo.States(StateId),
        CONSTRAINT UQ_Districts_State_Name UNIQUE (StateId, DistrictName)
    );
END;
GO

IF OBJECT_ID(N'dbo.Genders', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Genders (
        GenderId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        GenderName nvarchar(50) NOT NULL UNIQUE,
        SortOrder int NOT NULL CONSTRAINT DF_Genders_SortOrder DEFAULT(0),
        IsActive bit NOT NULL CONSTRAINT DF_Genders_IsActive DEFAULT(1),
        IsDeleted bit NOT NULL CONSTRAINT DF_Genders_IsDeleted DEFAULT(0),
        CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_Genders_CreatedAt DEFAULT(sysdatetime()),
        CreatedBy bigint NULL,
        UpdatedAt datetime2(3) NULL,
        UpdatedBy bigint NULL
    );
END;
GO

IF OBJECT_ID(N'dbo.Categories', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Categories (
        CategoryId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        CategoryName nvarchar(50) NOT NULL UNIQUE,
        SortOrder int NOT NULL CONSTRAINT DF_Categories_SortOrder DEFAULT(0),
        IsActive bit NOT NULL CONSTRAINT DF_Categories_IsActive DEFAULT(1),
        IsDeleted bit NOT NULL CONSTRAINT DF_Categories_IsDeleted DEFAULT(0),
        CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_Categories_CreatedAt DEFAULT(sysdatetime()),
        CreatedBy bigint NULL,
        UpdatedAt datetime2(3) NULL,
        UpdatedBy bigint NULL
    );
END;
GO

IF OBJECT_ID(N'dbo.LearningModes', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.LearningModes (
        LearningModeId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        ModeName nvarchar(50) NOT NULL UNIQUE,
        SortOrder int NOT NULL CONSTRAINT DF_LearningModes_SortOrder DEFAULT(0),
        IsActive bit NOT NULL CONSTRAINT DF_LearningModes_IsActive DEFAULT(1),
        IsDeleted bit NOT NULL CONSTRAINT DF_LearningModes_IsDeleted DEFAULT(0),
        CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_LearningModes_CreatedAt DEFAULT(sysdatetime()),
        CreatedBy bigint NULL,
        UpdatedAt datetime2(3) NULL,
        UpdatedBy bigint NULL
    );
END;
GO

IF OBJECT_ID(N'dbo.RegisterUnderOptions', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.RegisterUnderOptions (
        RegisterUnderId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        DisplayName nvarchar(150) NOT NULL UNIQUE,
        Designation nvarchar(100) NULL,
        BranchId bigint NULL,
        IsActive bit NOT NULL CONSTRAINT DF_RegisterUnder_IsActive DEFAULT(1),
        IsDeleted bit NOT NULL CONSTRAINT DF_RegisterUnder_IsDeleted DEFAULT(0),
        CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_RegisterUnder_CreatedAt DEFAULT(sysdatetime()),
        CreatedBy bigint NULL,
        UpdatedAt datetime2(3) NULL,
        UpdatedBy bigint NULL,
        CONSTRAINT FK_RegisterUnder_Branch FOREIGN KEY (BranchId) REFERENCES dbo.Branches(BranchId)
    );
END;
GO

-- 2. Extend Students & Courses for Country and DefaultFee
IF COL_LENGTH(N'dbo.Students', N'Country') IS NULL
    ALTER TABLE dbo.Students ADD Country nvarchar(100) NULL CONSTRAINT DF_Students_Country DEFAULT(N'India');
GO
IF COL_LENGTH(N'dbo.Courses', N'DefaultFee') IS NULL
    ALTER TABLE dbo.Courses ADD DefaultFee decimal(18,2) NULL;
GO

-- 3. Register /masters page in RBAC and grant Super Admin full permissions
DECLARE @AdminModuleId bigint = (SELECT TOP 1 ModuleId FROM dbo.Modules WHERE ModuleName = N'Administration');
DECLARE @MastersPageId bigint;
DECLARE @SuperAdminRoleId bigint = (SELECT TOP 1 RoleId FROM dbo.Roles WHERE RoleName = N'Super Admin' AND IsDeleted = 0);

IF @AdminModuleId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Pages WHERE RoutePath = N'/masters')
    INSERT dbo.Pages(ModuleId, PageName, RoutePath, Icon, SortOrder)
    VALUES(@AdminModuleId, N'Master Data', N'/masters', N'layers', 2);

SELECT @MastersPageId = PageId FROM dbo.Pages WHERE RoutePath = N'/masters';
IF @SuperAdminRoleId IS NOT NULL AND @MastersPageId IS NOT NULL
BEGIN
    INSERT dbo.RolePermissions(RoleId, PageId, PermissionId, IsGranted)
    SELECT @SuperAdminRoleId, @MastersPageId, pm.PermissionId, 1
    FROM dbo.Permissions pm
    WHERE pm.IsDeleted = 0
      AND NOT EXISTS (
          SELECT 1 FROM dbo.RolePermissions rp
          WHERE rp.RoleId = @SuperAdminRoleId AND rp.PageId = @MastersPageId AND rp.PermissionId = pm.PermissionId
      );
END;
GO

-- 4. Seed baseline master data (idempotent)
IF NOT EXISTS (SELECT 1 FROM dbo.Countries WHERE CountryName = N'India')
    INSERT dbo.Countries(CountryName, CountryCode, IsDefault, IsActive)
    VALUES(N'India', N'IN', 1, 1);

DECLARE @IndiaId bigint = (SELECT TOP 1 CountryId FROM dbo.Countries WHERE CountryName = N'India' AND IsDeleted = 0);
IF @IndiaId IS NOT NULL
BEGIN
    UPDATE dbo.Countries SET IsDefault = CASE WHEN CountryId = @IndiaId THEN 1 ELSE IsDefault END
    WHERE NOT EXISTS (SELECT 1 FROM dbo.Countries WHERE IsDefault = 1 AND IsDeleted = 0);

    INSERT dbo.States(CountryId, StateName, StateCode)
    SELECT @IndiaId, v.StateName, v.StateCode
    FROM (VALUES
        (N'Bihar', N'BR'),
        (N'Delhi', N'DL'),
        (N'Gujarat', N'GJ'),
        (N'Karnataka', N'KA'),
        (N'Maharashtra', N'MH'),
        (N'Rajasthan', N'RJ'),
        (N'Tamil Nadu', N'TN'),
        (N'Uttar Pradesh', N'UP'),
        (N'West Bengal', N'WB')
    ) v(StateName, StateCode)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.States s WHERE s.CountryId = @IndiaId AND s.StateName = v.StateName);

    INSERT dbo.Districts(StateId, DistrictName)
    SELECT s.StateId, d.DistrictName
    FROM (VALUES
        (N'Bihar', N'Patna'),
        (N'Bihar', N'Gaya'),
        (N'Bihar', N'Muzaffarpur'),
        (N'Delhi', N'New Delhi'),
        (N'Delhi', N'Central Delhi'),
        (N'Delhi', N'South Delhi'),
        (N'Gujarat', N'Ahmedabad'),
        (N'Gujarat', N'Surat'),
        (N'Karnataka', N'Bengaluru Urban'),
        (N'Karnataka', N'Mysuru'),
        (N'Maharashtra', N'Mumbai'),
        (N'Maharashtra', N'Pune'),
        (N'Maharashtra', N'Nagpur'),
        (N'Rajasthan', N'Jaipur'),
        (N'Rajasthan', N'Jodhpur'),
        (N'Tamil Nadu', N'Chennai'),
        (N'Tamil Nadu', N'Coimbatore'),
        (N'Uttar Pradesh', N'Lucknow'),
        (N'Uttar Pradesh', N'Varanasi'),
        (N'Uttar Pradesh', N'Prayagraj'),
        (N'West Bengal', N'Kolkata'),
        (N'West Bengal', N'Howrah')
    ) d(StateName, DistrictName)
    JOIN dbo.States s ON s.CountryId = @IndiaId AND s.StateName = d.StateName
    WHERE NOT EXISTS (SELECT 1 FROM dbo.Districts dt WHERE dt.StateId = s.StateId AND dt.DistrictName = d.DistrictName);
END;

INSERT dbo.Genders(GenderName, SortOrder)
SELECT v.GenderName, v.SortOrder
FROM (VALUES (N'Female', 1), (N'Male', 2), (N'Other', 3)) v(GenderName, SortOrder)
WHERE NOT EXISTS (SELECT 1 FROM dbo.Genders g WHERE g.GenderName = v.GenderName);

INSERT dbo.Categories(CategoryName, SortOrder)
SELECT v.CategoryName, v.SortOrder
FROM (VALUES (N'General', 1), (N'OBC', 2), (N'SC', 3), (N'ST', 4), (N'EWS', 5), (N'Other', 6)) v(CategoryName, SortOrder)
WHERE NOT EXISTS (SELECT 1 FROM dbo.Categories c WHERE c.CategoryName = v.CategoryName);

INSERT dbo.LearningModes(ModeName, SortOrder)
SELECT v.ModeName, v.SortOrder
FROM (VALUES (N'Offline', 1), (N'Online', 2), (N'Hybrid', 3)) v(ModeName, SortOrder)
WHERE NOT EXISTS (SELECT 1 FROM dbo.LearningModes l WHERE l.ModeName = v.ModeName);

INSERT dbo.RegisterUnderOptions(DisplayName, Designation)
SELECT v.DisplayName, v.Designation
FROM (VALUES
    (N'Super Administrator', N'Head Office'),
    (N'Admission Counselor', N'Counseling Desk'),
    (N'Direct Walk-in', N'Front Office'),
    (N'Online Portal', N'Digital Admissions')
) v(DisplayName, Designation)
WHERE NOT EXISTS (SELECT 1 FROM dbo.RegisterUnderOptions r WHERE r.DisplayName = v.DisplayName);

IF NOT EXISTS (SELECT 1 FROM dbo.Courses WHERE IsDeleted = 0)
BEGIN
    INSERT dbo.Courses(BranchId, CourseName, CourseCode, DurationMonths, DefaultFee, IsActive)
    VALUES
        (NULL, N'Diploma in Computer Applications', N'DCA', 6, 6500.00, 1),
        (NULL, N'Advanced Diploma in Computer Applications', N'ADCA', 12, 12000.00, 1),
        (NULL, N'Tally Prime with GST', N'TALLY', 3, 4500.00, 1);
END;
GO

-- 5. Update sp_Student_Register to store Country (default India) and validate Branch
CREATE OR ALTER PROCEDURE dbo.sp_Student_Register
    @BranchId bigint,
    @CreatedBy bigint,
    @CourseId bigint,
    @BatchId bigint = NULL,
    @Title nvarchar(10),
    @ApplicantName nvarchar(150),
    @Relationship nvarchar(40),
    @FatherName nvarchar(150),
    @MotherName nvarchar(150),
    @Gender nvarchar(20),
    @DateOfBirth date,
    @RegisteredUnder nvarchar(150),
    @PasswordHash nvarchar(500),
    @CourseFee decimal(18,2),
    @AdmissionDate date,
    @Email nvarchar(255),
    @Mobile nvarchar(30),
    @GuardianPhone nvarchar(30),
    @ProtectedAadhaar nvarchar(max),
    @LearningMode nvarchar(30),
    @HigherEducation nvarchar(100),
    @Category nvarchar(50),
    @QualificationDocumentData varbinary(max) = NULL,
    @QualificationDocumentContentType nvarchar(100) = NULL,
    @PhotoData varbinary(max) = NULL,
    @PhotoContentType nvarchar(100) = NULL,
    @SignatureData varbinary(max) = NULL,
    @SignatureContentType nvarchar(100) = NULL,
    @Address nvarchar(500),
    @Country nvarchar(100) = N'India',
    @State nvarchar(100),
    @District nvarchar(100),
    @PinCode nvarchar(10),
    @SheetNo nvarchar(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM dbo.Branches WHERE BranchId = @BranchId AND IsActive = 1 AND IsDeleted = 0)
            THROW 50009, 'Selected branch is unavailable.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.Courses WHERE CourseId = @CourseId AND IsActive = 1 AND IsDeleted = 0
                       AND (BranchId = @BranchId OR BranchId IS NULL))
            THROW 50010, 'Selected course is unavailable for this branch.', 1;
        IF @BatchId IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.Batches WHERE BatchId = @BatchId AND CourseId = @CourseId AND IsActive = 1 AND IsDeleted = 0
              AND (BranchId = @BranchId OR BranchId IS NULL)
        )
            THROW 50011, 'Selected batch is unavailable for this course and branch.', 1;

        DECLARE @AdmissionNumber nvarchar(50) =
            N'GA-' + CONVERT(nvarchar(4), YEAR(SYSDATETIME())) + N'-' +
            RIGHT(N'000000' + CONVERT(nvarchar(20), NEXT VALUE FOR dbo.StudentRegistrationSequence), 6);

        INSERT dbo.Students(
            BranchId, AdmissionNumber, FullName, Email, Phone, DateOfBirth, IsActive,
            CreatedBy, Title, Relationship, FatherName, MotherName, Gender, GuardianPhone,
            ProtectedAadhaar, LearningMode, HigherEducation, Category, Address, Country, State, District,
            PinCode, SheetNo, RegisteredUnder, PasswordHash, CourseId, BatchId, CourseFee,
            AdmissionDate, QualificationDocumentData, QualificationDocumentContentType,
            PhotoData, PhotoContentType, SignatureData, SignatureContentType
        )
        VALUES(
            @BranchId, @AdmissionNumber, @ApplicantName, @Email, @Mobile, @DateOfBirth, 1,
            @CreatedBy, @Title, @Relationship, @FatherName, @MotherName, @Gender, @GuardianPhone,
            @ProtectedAadhaar, @LearningMode, @HigherEducation, @Category, @Address, COALESCE(NULLIF(LTRIM(RTRIM(@Country)), N''), N'India'),
            @State, @District, @PinCode, @SheetNo, @RegisteredUnder, @PasswordHash, @CourseId, @BatchId, @CourseFee,
            @AdmissionDate, @QualificationDocumentData, @QualificationDocumentContentType,
            @PhotoData, @PhotoContentType, @SignatureData, @SignatureContentType
        );
        DECLARE @StudentId bigint = SCOPE_IDENTITY();

        INSERT dbo.Admissions(BranchId, StudentId, CourseId, ApplicantName, Email, Phone, Status, CreatedBy, RegistrationFee)
        VALUES(@BranchId, @StudentId, @CourseId, @ApplicantName, @Email, @Mobile, N'Admitted', @CreatedBy, @CourseFee);

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, BranchId, AfterJson)
        VALUES(@CreatedBy, N'Register', N'Student', CONVERT(nvarchar(100), @StudentId), @BranchId,
               (SELECT @StudentId AS StudentId, @AdmissionNumber AS AdmissionNumber, @CourseId AS CourseId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));

        COMMIT TRAN;
        SELECT @StudentId AS StudentId, @AdmissionNumber AS AdmissionNumber;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

-- 6. Master read & registration options procedures
CREATE OR ALTER PROCEDURE dbo.sp_Course_GetAvailableForRegistration
    @UserId bigint,
    @BranchId bigint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsSuperAdmin bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0 AND r.RoleName = N'Super Admin' AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;
    SELECT CourseId, CourseName, CourseCode, DurationMonths, DefaultFee, BranchId
    FROM dbo.Courses
    WHERE IsDeleted = 0 AND IsActive = 1 AND (@IsSuperAdmin = 1 OR BranchId = @BranchId OR BranchId IS NULL)
    ORDER BY CourseName;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Master_GetRegistrationOptions
    @UserId bigint,
    @BranchId bigint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsSuperAdmin bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0 AND r.RoleName = N'Super Admin' AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    SELECT GenderId, GenderName FROM dbo.Genders WHERE IsDeleted = 0 AND IsActive = 1 ORDER BY SortOrder, GenderName;
    SELECT CourseId, CourseName, CourseCode, DurationMonths, DefaultFee, BranchId
    FROM dbo.Courses
    WHERE IsDeleted = 0 AND IsActive = 1 AND (@IsSuperAdmin = 1 OR BranchId = @BranchId OR BranchId IS NULL)
    ORDER BY CourseName;
    SELECT RegisterUnderId, DisplayName, Designation, BranchId
    FROM dbo.RegisterUnderOptions
    WHERE IsDeleted = 0 AND IsActive = 1 AND (@IsSuperAdmin = 1 OR BranchId = @BranchId OR BranchId IS NULL)
    ORDER BY DisplayName;
    SELECT BranchId, BranchName, BranchCode
    FROM dbo.Branches
    WHERE IsDeleted = 0 AND IsActive = 1 AND (@IsSuperAdmin = 1 OR BranchId = @BranchId)
    ORDER BY BranchName;
    SELECT CategoryId, CategoryName FROM dbo.Categories WHERE IsDeleted = 0 AND IsActive = 1 ORDER BY SortOrder, CategoryName;
    SELECT LearningModeId, ModeName FROM dbo.LearningModes WHERE IsDeleted = 0 AND IsActive = 1 ORDER BY SortOrder, ModeName;
    SELECT CountryId, CountryName, CountryCode, IsDefault FROM dbo.Countries WHERE IsDeleted = 0 AND IsActive = 1 ORDER BY IsDefault DESC, CountryName;
    SELECT StateId, CountryId, StateName, StateCode FROM dbo.States WHERE IsDeleted = 0 AND IsActive = 1 ORDER BY StateName;
    SELECT DistrictId, StateId, DistrictName FROM dbo.Districts WHERE IsDeleted = 0 AND IsActive = 1 ORDER BY DistrictName;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Master_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT GenderId, GenderName, SortOrder, IsActive FROM dbo.Genders WHERE IsDeleted = 0 ORDER BY SortOrder, GenderName;
    SELECT c.CourseId, c.BranchId, b.BranchName, c.CourseName, c.CourseCode, c.DurationMonths, c.DefaultFee, c.IsActive
    FROM dbo.Courses c
    LEFT JOIN dbo.Branches b ON b.BranchId = c.BranchId
    WHERE c.IsDeleted = 0
    ORDER BY c.CourseName;
    SELECT r.RegisterUnderId, r.DisplayName, r.Designation, r.BranchId, b.BranchName, r.IsActive
    FROM dbo.RegisterUnderOptions r
    LEFT JOIN dbo.Branches b ON b.BranchId = r.BranchId
    WHERE r.IsDeleted = 0
    ORDER BY r.DisplayName;
    SELECT BranchId, BranchName, BranchCode, Address, City, Phone, Email, IsActive
    FROM dbo.Branches
    WHERE IsDeleted = 0
    ORDER BY BranchName;
    SELECT CategoryId, CategoryName, SortOrder, IsActive FROM dbo.Categories WHERE IsDeleted = 0 ORDER BY SortOrder, CategoryName;
    SELECT LearningModeId, ModeName, SortOrder, IsActive FROM dbo.LearningModes WHERE IsDeleted = 0 ORDER BY SortOrder, ModeName;
    SELECT CountryId, CountryName, CountryCode, IsDefault, IsActive FROM dbo.Countries WHERE IsDeleted = 0 ORDER BY IsDefault DESC, CountryName;
    SELECT s.StateId, s.CountryId, c.CountryName, s.StateName, s.StateCode, s.IsActive
    FROM dbo.States s
    JOIN dbo.Countries c ON c.CountryId = s.CountryId
    WHERE s.IsDeleted = 0
    ORDER BY c.CountryName, s.StateName;
    SELECT d.DistrictId, d.StateId, s.StateName, d.DistrictName, d.IsActive
    FROM dbo.Districts d
    JOIN dbo.States s ON s.StateId = d.StateId
    WHERE d.IsDeleted = 0
    ORDER BY s.StateName, d.DistrictName;
END;
GO

-- 7. Master upsert/delete procedures
CREATE OR ALTER PROCEDURE dbo.sp_Master_Gender_Upsert
    @Id bigint = NULL, @Name nvarchar(50), @SortOrder int = 0, @IsActive bit = 1, @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.Genders WHERE GenderName = @Name AND (@Id IS NULL OR GenderId <> @Id) AND IsDeleted = 0)
        THROW 50020, 'Gender already exists.', 1;
    IF @Id IS NULL
    BEGIN
        INSERT dbo.Genders(GenderName, SortOrder, IsActive, CreatedBy) VALUES(@Name, @SortOrder, @IsActive, @ActorUserId);
        SELECT CAST(SCOPE_IDENTITY() AS bigint);
        RETURN;
    END;
    UPDATE dbo.Genders SET GenderName = @Name, SortOrder = @SortOrder, IsActive = @IsActive, UpdatedAt = SYSDATETIME(), UpdatedBy = @ActorUserId
    WHERE GenderId = @Id AND IsDeleted = 0;
    SELECT @Id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Master_Category_Upsert
    @Id bigint = NULL, @Name nvarchar(50), @SortOrder int = 0, @IsActive bit = 1, @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.Categories WHERE CategoryName = @Name AND (@Id IS NULL OR CategoryId <> @Id) AND IsDeleted = 0)
        THROW 50021, 'Category already exists.', 1;
    IF @Id IS NULL
    BEGIN
        INSERT dbo.Categories(CategoryName, SortOrder, IsActive, CreatedBy) VALUES(@Name, @SortOrder, @IsActive, @ActorUserId);
        SELECT CAST(SCOPE_IDENTITY() AS bigint);
        RETURN;
    END;
    UPDATE dbo.Categories SET CategoryName = @Name, SortOrder = @SortOrder, IsActive = @IsActive, UpdatedAt = SYSDATETIME(), UpdatedBy = @ActorUserId
    WHERE CategoryId = @Id AND IsDeleted = 0;
    SELECT @Id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Master_LearningMode_Upsert
    @Id bigint = NULL, @Name nvarchar(50), @SortOrder int = 0, @IsActive bit = 1, @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.LearningModes WHERE ModeName = @Name AND (@Id IS NULL OR LearningModeId <> @Id) AND IsDeleted = 0)
        THROW 50022, 'Learning mode already exists.', 1;
    IF @Id IS NULL
    BEGIN
        INSERT dbo.LearningModes(ModeName, SortOrder, IsActive, CreatedBy) VALUES(@Name, @SortOrder, @IsActive, @ActorUserId);
        SELECT CAST(SCOPE_IDENTITY() AS bigint);
        RETURN;
    END;
    UPDATE dbo.LearningModes SET ModeName = @Name, SortOrder = @SortOrder, IsActive = @IsActive, UpdatedAt = SYSDATETIME(), UpdatedBy = @ActorUserId
    WHERE LearningModeId = @Id AND IsDeleted = 0;
    SELECT @Id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Master_RegisterUnder_Upsert
    @Id bigint = NULL, @DisplayName nvarchar(150), @Designation nvarchar(100) = NULL, @BranchId bigint = NULL, @IsActive bit = 1, @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.RegisterUnderOptions WHERE DisplayName = @DisplayName AND (@Id IS NULL OR RegisterUnderId <> @Id) AND IsDeleted = 0)
        THROW 50023, 'Register Under entry already exists.', 1;
    IF @Id IS NULL
    BEGIN
        INSERT dbo.RegisterUnderOptions(DisplayName, Designation, BranchId, IsActive, CreatedBy)
        VALUES(@DisplayName, @Designation, @BranchId, @IsActive, @ActorUserId);
        SELECT CAST(SCOPE_IDENTITY() AS bigint);
        RETURN;
    END;
    UPDATE dbo.RegisterUnderOptions
    SET DisplayName = @DisplayName, Designation = @Designation, BranchId = @BranchId, IsActive = @IsActive,
        UpdatedAt = SYSDATETIME(), UpdatedBy = @ActorUserId
    WHERE RegisterUnderId = @Id AND IsDeleted = 0;
    SELECT @Id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Master_Course_Upsert
    @Id bigint = NULL, @BranchId bigint = NULL, @CourseName nvarchar(150), @CourseCode nvarchar(30),
    @DurationMonths int = NULL, @DefaultFee decimal(18,2) = NULL, @IsActive bit = 1, @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.Courses WHERE CourseCode = @CourseCode AND COALESCE(BranchId, 0) = COALESCE(@BranchId, 0)
               AND (@Id IS NULL OR CourseId <> @Id) AND IsDeleted = 0)
        THROW 50024, 'Course code already exists for this branch.', 1;
    IF @Id IS NULL
    BEGIN
        INSERT dbo.Courses(BranchId, CourseName, CourseCode, DurationMonths, DefaultFee, IsActive, CreatedBy)
        VALUES(@BranchId, @CourseName, @CourseCode, @DurationMonths, @DefaultFee, @IsActive, @ActorUserId);
        SELECT CAST(SCOPE_IDENTITY() AS bigint);
        RETURN;
    END;
    UPDATE dbo.Courses
    SET BranchId = @BranchId, CourseName = @CourseName, CourseCode = @CourseCode,
        DurationMonths = @DurationMonths, DefaultFee = @DefaultFee, IsActive = @IsActive,
        UpdatedAt = SYSDATETIME(), UpdatedBy = @ActorUserId
    WHERE CourseId = @Id AND IsDeleted = 0;
    SELECT @Id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Master_Branch_Upsert
    @Id bigint = NULL, @BranchName nvarchar(150), @BranchCode nvarchar(30), @Address nvarchar(500) = NULL,
    @City nvarchar(100) = NULL, @Phone nvarchar(30) = NULL, @Email nvarchar(255) = NULL,
    @IsActive bit = 1, @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.Branches WHERE BranchCode = @BranchCode AND (@Id IS NULL OR BranchId <> @Id) AND IsDeleted = 0)
        THROW 50025, 'Branch code already exists.', 1;
    IF @Id IS NULL
    BEGIN
        INSERT dbo.Branches(BranchName, BranchCode, Address, City, Phone, Email, IsActive, CreatedBy)
        VALUES(@BranchName, @BranchCode, @Address, @City, @Phone, @Email, @IsActive, @ActorUserId);
        SELECT CAST(SCOPE_IDENTITY() AS bigint);
        RETURN;
    END;
    UPDATE dbo.Branches
    SET BranchName = @BranchName, BranchCode = @BranchCode, Address = @Address, City = @City,
        Phone = @Phone, Email = @Email, IsActive = @IsActive, UpdatedAt = SYSDATETIME(), UpdatedBy = @ActorUserId
    WHERE BranchId = @Id AND IsDeleted = 0;
    SELECT @Id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Master_Country_Upsert
    @Id bigint = NULL, @CountryName nvarchar(100), @CountryCode nvarchar(10) = NULL,
    @IsDefault bit = 0, @IsActive bit = 1, @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF EXISTS (SELECT 1 FROM dbo.Countries WHERE CountryName = @CountryName AND (@Id IS NULL OR CountryId <> @Id) AND IsDeleted = 0)
            THROW 50026, 'Country already exists.', 1;
        IF @IsDefault = 1
            UPDATE dbo.Countries SET IsDefault = 0 WHERE IsDefault = 1;
        IF @Id IS NULL
        BEGIN
            INSERT dbo.Countries(CountryName, CountryCode, IsDefault, IsActive, CreatedBy)
            VALUES(@CountryName, @CountryCode, @IsDefault, @IsActive, @ActorUserId);
            SET @Id = SCOPE_IDENTITY();
        END
        ELSE
        BEGIN
            UPDATE dbo.Countries
            SET CountryName = @CountryName, CountryCode = @CountryCode, IsDefault = @IsDefault,
                IsActive = @IsActive, UpdatedAt = SYSDATETIME(), UpdatedBy = @ActorUserId
            WHERE CountryId = @Id AND IsDeleted = 0;
        END;
        COMMIT TRAN;
        SELECT @Id;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Master_State_Upsert
    @Id bigint = NULL, @CountryId bigint, @StateName nvarchar(100), @StateCode nvarchar(15) = NULL,
    @IsActive bit = 1, @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.States WHERE CountryId = @CountryId AND StateName = @StateName
               AND (@Id IS NULL OR StateId <> @Id) AND IsDeleted = 0)
        THROW 50027, 'State already exists for this country.', 1;
    IF @Id IS NULL
    BEGIN
        INSERT dbo.States(CountryId, StateName, StateCode, IsActive, CreatedBy)
        VALUES(@CountryId, @StateName, @StateCode, @IsActive, @ActorUserId);
        SELECT CAST(SCOPE_IDENTITY() AS bigint);
        RETURN;
    END;
    UPDATE dbo.States
    SET CountryId = @CountryId, StateName = @StateName, StateCode = @StateCode,
        IsActive = @IsActive, UpdatedAt = SYSDATETIME(), UpdatedBy = @ActorUserId
    WHERE StateId = @Id AND IsDeleted = 0;
    SELECT @Id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Master_District_Upsert
    @Id bigint = NULL, @StateId bigint, @DistrictName nvarchar(100),
    @IsActive bit = 1, @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.Districts WHERE StateId = @StateId AND DistrictName = @DistrictName
               AND (@Id IS NULL OR DistrictId <> @Id) AND IsDeleted = 0)
        THROW 50028, 'District already exists for this state.', 1;
    IF @Id IS NULL
    BEGIN
        INSERT dbo.Districts(StateId, DistrictName, IsActive, CreatedBy)
        VALUES(@StateId, @DistrictName, @IsActive, @ActorUserId);
        SELECT CAST(SCOPE_IDENTITY() AS bigint);
        RETURN;
    END;
    UPDATE dbo.Districts
    SET StateId = @StateId, DistrictName = @DistrictName,
        IsActive = @IsActive, UpdatedAt = SYSDATETIME(), UpdatedBy = @ActorUserId
    WHERE DistrictId = @Id AND IsDeleted = 0;
    SELECT @Id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Master_SoftDelete
    @EntityType nvarchar(40),
    @Id bigint,
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    IF @EntityType = N'gender'
        UPDATE dbo.Genders SET IsDeleted = 1, IsActive = 0, UpdatedAt = SYSDATETIME(), UpdatedBy = @ActorUserId WHERE GenderId = @Id;
    ELSE IF @EntityType = N'category'
        UPDATE dbo.Categories SET IsDeleted = 1, IsActive = 0, UpdatedAt = SYSDATETIME(), UpdatedBy = @ActorUserId WHERE CategoryId = @Id;
    ELSE IF @EntityType = N'learning-mode'
        UPDATE dbo.LearningModes SET IsDeleted = 1, IsActive = 0, UpdatedAt = SYSDATETIME(), UpdatedBy = @ActorUserId WHERE LearningModeId = @Id;
    ELSE IF @EntityType = N'register-under'
        UPDATE dbo.RegisterUnderOptions SET IsDeleted = 1, IsActive = 0, UpdatedAt = SYSDATETIME(), UpdatedBy = @ActorUserId WHERE RegisterUnderId = @Id;
    ELSE IF @EntityType = N'course'
        UPDATE dbo.Courses SET IsDeleted = 1, IsActive = 0, UpdatedAt = SYSDATETIME(), UpdatedBy = @ActorUserId WHERE CourseId = @Id;
    ELSE IF @EntityType = N'branch'
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.Users WHERE BranchId = @Id AND IsDeleted = 0)
            OR EXISTS (SELECT 1 FROM dbo.Students WHERE BranchId = @Id AND IsDeleted = 0)
            THROW 50029, 'Branch is assigned to users or students and cannot be deleted.', 1;
        UPDATE dbo.Branches SET IsDeleted = 1, IsActive = 0, UpdatedAt = SYSDATETIME(), UpdatedBy = @ActorUserId WHERE BranchId = @Id;
    END
    ELSE IF @EntityType = N'country'
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.Countries WHERE CountryId = @Id AND IsDefault = 1)
            THROW 50030, 'Default country cannot be deleted.', 1;
        UPDATE dbo.Countries SET IsDeleted = 1, IsActive = 0, UpdatedAt = SYSDATETIME(), UpdatedBy = @ActorUserId WHERE CountryId = @Id;
    END
    ELSE IF @EntityType = N'state'
        UPDATE dbo.States SET IsDeleted = 1, IsActive = 0, UpdatedAt = SYSDATETIME(), UpdatedBy = @ActorUserId WHERE StateId = @Id;
    ELSE IF @EntityType = N'district'
        UPDATE dbo.Districts SET IsDeleted = 1, IsActive = 0, UpdatedAt = SYSDATETIME(), UpdatedBy = @ActorUserId WHERE DistrictId = @Id;
    ELSE
        THROW 50031, 'Unknown master entity type.', 1;
    SELECT CAST(1 AS bit) AS Succeeded;
END;
GO
GO

-- ============================================================================
-- SOURCE: 09_ManualRegistrationNumber.sql
-- ============================================================================
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF COL_LENGTH(N'dbo.Students', N'RegistrationNumber') IS NULL
    ALTER TABLE dbo.Students ADD RegistrationNumber nvarchar(50) NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Students') AND name = N'UX_Students_RegistrationNumber')
    CREATE UNIQUE INDEX UX_Students_RegistrationNumber
        ON dbo.Students(RegistrationNumber)
        WHERE RegistrationNumber IS NOT NULL AND IsDeleted = 0;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Student_Register
    @BranchId bigint,
    @CreatedBy bigint,
    @CourseId bigint,
    @BatchId bigint = NULL,
    @RegistrationNumber nvarchar(50),
    @Title nvarchar(10),
    @ApplicantName nvarchar(150),
    @Relationship nvarchar(40),
    @FatherName nvarchar(150),
    @MotherName nvarchar(150),
    @Gender nvarchar(20),
    @DateOfBirth date,
    @RegisteredUnder nvarchar(150),
    @PasswordHash nvarchar(500),
    @CourseFee decimal(18,2),
    @AdmissionDate date,
    @Email nvarchar(255),
    @Mobile nvarchar(30),
    @GuardianPhone nvarchar(30),
    @ProtectedAadhaar nvarchar(max),
    @LearningMode nvarchar(30),
    @HigherEducation nvarchar(100),
    @Category nvarchar(50),
    @QualificationDocumentData varbinary(max) = NULL,
    @QualificationDocumentContentType nvarchar(100) = NULL,
    @PhotoData varbinary(max) = NULL,
    @PhotoContentType nvarchar(100) = NULL,
    @SignatureData varbinary(max) = NULL,
    @SignatureContentType nvarchar(100) = NULL,
    @Address nvarchar(500),
    @Country nvarchar(100) = N'India',
    @State nvarchar(100),
    @District nvarchar(100),
    @PinCode nvarchar(10),
    @SheetNo nvarchar(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        SET @RegistrationNumber = NULLIF(LTRIM(RTRIM(@RegistrationNumber)), N'');
        IF @RegistrationNumber IS NULL
            THROW 50012, 'Registration number (Redg No.) is required.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Students WHERE RegistrationNumber = @RegistrationNumber AND IsDeleted = 0)
            THROW 50013, 'This registration number (Redg No.) already exists.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Branches WHERE BranchId = @BranchId AND IsActive = 1 AND IsDeleted = 0)
            THROW 50009, 'Selected branch is unavailable.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.Courses WHERE CourseId = @CourseId AND IsActive = 1 AND IsDeleted = 0
                       AND (BranchId = @BranchId OR BranchId IS NULL))
            THROW 50010, 'Selected course is unavailable for this branch.', 1;
        IF @BatchId IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.Batches WHERE BatchId = @BatchId AND CourseId = @CourseId AND IsActive = 1 AND IsDeleted = 0
              AND (BranchId = @BranchId OR BranchId IS NULL)
        )
            THROW 50011, 'Selected batch is unavailable for this course and branch.', 1;

        DECLARE @AdmissionNumber nvarchar(50) =
            N'GA-' + CONVERT(nvarchar(4), YEAR(SYSDATETIME())) + N'-' +
            RIGHT(N'000000' + CONVERT(nvarchar(20), NEXT VALUE FOR dbo.StudentRegistrationSequence), 6);

        INSERT dbo.Students(
            BranchId, AdmissionNumber, RegistrationNumber, FullName, Email, Phone, DateOfBirth, IsActive,
            CreatedBy, Title, Relationship, FatherName, MotherName, Gender, GuardianPhone,
            ProtectedAadhaar, LearningMode, HigherEducation, Category, Address, Country, State, District,
            PinCode, SheetNo, RegisteredUnder, PasswordHash, CourseId, BatchId, CourseFee,
            AdmissionDate, QualificationDocumentData, QualificationDocumentContentType,
            PhotoData, PhotoContentType, SignatureData, SignatureContentType
        )
        VALUES(
            @BranchId, @AdmissionNumber, @RegistrationNumber, @ApplicantName, @Email, @Mobile, @DateOfBirth, 1,
            @CreatedBy, @Title, @Relationship, @FatherName, @MotherName, @Gender, @GuardianPhone,
            @ProtectedAadhaar, @LearningMode, @HigherEducation, @Category, @Address, COALESCE(NULLIF(LTRIM(RTRIM(@Country)), N''), N'India'),
            @State, @District, @PinCode, @SheetNo, @RegisteredUnder, @PasswordHash, @CourseId, @BatchId, @CourseFee,
            @AdmissionDate, @QualificationDocumentData, @QualificationDocumentContentType,
            @PhotoData, @PhotoContentType, @SignatureData, @SignatureContentType
        );
        DECLARE @StudentId bigint = SCOPE_IDENTITY();

        INSERT dbo.Admissions(BranchId, StudentId, CourseId, ApplicantName, Email, Phone, Status, CreatedBy, RegistrationFee)
        VALUES(@BranchId, @StudentId, @CourseId, @ApplicantName, @Email, @Mobile, N'Admitted', @CreatedBy, @CourseFee);

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, BranchId, AfterJson)
        VALUES(@CreatedBy, N'Register', N'Student', CONVERT(nvarchar(100), @StudentId), @BranchId,
               (SELECT @StudentId AS StudentId, @AdmissionNumber AS AdmissionNumber, @RegistrationNumber AS RegistrationNumber, @CourseId AS CourseId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));

        COMMIT TRAN;
        SELECT @StudentId AS StudentId, @AdmissionNumber AS AdmissionNumber, @RegistrationNumber AS RegistrationNumber;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Student_GetAll
    @UserId bigint,
    @BranchId bigint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsSuperAdmin bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0 AND r.RoleName = N'Super Admin' AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    SELECT s.StudentId, s.AdmissionNumber, s.RegistrationNumber, s.FullName, s.Email, s.Phone, s.DateOfBirth,
           s.IsActive, b.BranchName, s.CreatedAt
    FROM dbo.Students s
    JOIN dbo.Branches b ON b.BranchId = s.BranchId
    WHERE s.IsDeleted = 0 AND (@IsSuperAdmin = 1 OR s.BranchId = @BranchId)
    ORDER BY s.CreatedAt DESC, s.StudentId DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Admission_GetAll
    @UserId bigint,
    @BranchId bigint = NULL,
    @Take int = 50
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsSuperAdmin bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0 AND r.RoleName = N'Super Admin' AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;
    IF @Take < 1 OR @Take > 100 SET @Take = 50;

    SELECT TOP (@Take) a.AdmissionId, s.RegistrationNumber, a.ApplicantName, a.Email, a.Phone, a.Status,
           c.CourseName, b.BranchName, a.CreatedAt
    FROM dbo.Admissions a
    JOIN dbo.Branches b ON b.BranchId = a.BranchId
    LEFT JOIN dbo.Students s ON s.StudentId = a.StudentId
    LEFT JOIN dbo.Courses c ON c.CourseId = a.CourseId
    WHERE a.IsDeleted = 0 AND (@IsSuperAdmin = 1 OR a.BranchId = @BranchId)
    ORDER BY a.CreatedAt DESC, a.AdmissionId DESC;
END;
GO
GO

-- ============================================================================
-- SOURCE: 10_StudentEnquiry.sql
-- ============================================================================
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF COL_LENGTH(N'dbo.Admissions', N'AlternativePhone') IS NULL
    ALTER TABLE dbo.Admissions ADD AlternativePhone nvarchar(30) NULL;
IF COL_LENGTH(N'dbo.Admissions', N'Address') IS NULL
    ALTER TABLE dbo.Admissions ADD Address nvarchar(500) NULL;
IF COL_LENGTH(N'dbo.Admissions', N'Remarks') IS NULL
    ALTER TABLE dbo.Admissions ADD Remarks nvarchar(1000) NULL;
GO

-- Register /enquiries page in RBAC and grant Super Admin full permissions
DECLARE @AdmissionsModuleId bigint = (SELECT TOP 1 ModuleId FROM dbo.Modules WHERE ModuleName = N'Admissions');
DECLARE @EnquiryPageId bigint;
DECLARE @SuperAdminRoleId bigint = (SELECT TOP 1 RoleId FROM dbo.Roles WHERE RoleName = N'Super Admin' AND IsDeleted = 0);

IF @AdmissionsModuleId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Pages WHERE RoutePath = N'/enquiries')
    INSERT dbo.Pages(ModuleId, PageName, RoutePath, Icon, SortOrder)
    VALUES(@AdmissionsModuleId, N'Student Enquiry', N'/enquiries', N'message-square', 0);

SELECT @EnquiryPageId = PageId FROM dbo.Pages WHERE RoutePath = N'/enquiries';
IF @SuperAdminRoleId IS NOT NULL AND @EnquiryPageId IS NOT NULL
BEGIN
    INSERT dbo.RolePermissions(RoleId, PageId, PermissionId, IsGranted)
    SELECT @SuperAdminRoleId, @EnquiryPageId, pm.PermissionId, 1
    FROM dbo.Permissions pm
    WHERE pm.IsDeleted = 0
      AND NOT EXISTS (
          SELECT 1 FROM dbo.RolePermissions rp
          WHERE rp.RoleId = @SuperAdminRoleId AND rp.PageId = @EnquiryPageId AND rp.PermissionId = pm.PermissionId
      );
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Enquiry_GetAll
    @UserId bigint,
    @BranchId bigint = NULL,
    @Search nvarchar(150) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsSuperAdmin bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0 AND r.RoleName = N'Super Admin' AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    SET @Search = NULLIF(LTRIM(RTRIM(@Search)), N'');

    SELECT
        a.AdmissionId AS EnquiryId,
        a.BranchId,
        b.BranchName,
        a.CourseId,
        c.CourseName,
        c.CourseCode,
        a.ApplicantName AS StudentName,
        a.Phone AS MobileNumber,
        a.AlternativePhone AS AlternativeMobileNumber,
        a.Email,
        a.Address,
        a.Remarks,
        a.Status,
        a.CreatedAt
    FROM dbo.Admissions a
    JOIN dbo.Branches b ON b.BranchId = a.BranchId
    LEFT JOIN dbo.Courses c ON c.CourseId = a.CourseId
    WHERE a.IsDeleted = 0
      AND a.StudentId IS NULL
      AND (@IsSuperAdmin = 1 OR a.BranchId = @BranchId)
      AND (
          @Search IS NULL
          OR a.ApplicantName LIKE N'%' + @Search + N'%'
          OR a.Phone LIKE N'%' + @Search + N'%'
          OR a.AlternativePhone LIKE N'%' + @Search + N'%'
          OR a.Email LIKE N'%' + @Search + N'%'
          OR c.CourseName LIKE N'%' + @Search + N'%'
          OR a.Remarks LIKE N'%' + @Search + N'%'
      )
    ORDER BY a.CreatedAt DESC, a.AdmissionId DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Enquiry_Create
    @BranchId bigint = NULL,
    @CourseId bigint,
    @StudentName nvarchar(150),
    @MobileNumber nvarchar(30),
    @AlternativeMobileNumber nvarchar(30) = NULL,
    @Email nvarchar(255),
    @Address nvarchar(500),
    @Remarks nvarchar(1000),
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF @BranchId IS NULL
            SELECT TOP 1 @BranchId = BranchId FROM dbo.Branches WHERE IsActive = 1 AND IsDeleted = 0 ORDER BY BranchId;

        IF @BranchId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.Branches WHERE BranchId = @BranchId AND IsActive = 1 AND IsDeleted = 0)
            THROW 50040, 'A valid active branch is required.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Courses WHERE CourseId = @CourseId AND IsActive = 1 AND IsDeleted = 0
                       AND (BranchId = @BranchId OR BranchId IS NULL))
            THROW 50041, 'Selected course is unavailable.', 1;

        INSERT dbo.Admissions(
            BranchId, StudentId, CourseId, ApplicantName, Email, Phone,
            AlternativePhone, Address, Remarks, Status, CreatedBy, RegistrationFee
        )
        VALUES(
            @BranchId, NULL, @CourseId, @StudentName, @Email, @MobileNumber,
            @AlternativeMobileNumber, @Address, @Remarks, N'Enquiry', @ActorUserId, 0
        );
        DECLARE @EnquiryId bigint = SCOPE_IDENTITY();

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, BranchId, AfterJson)
        VALUES(@ActorUserId, N'Create', N'StudentEnquiry', CONVERT(nvarchar(100), @EnquiryId), @BranchId,
               (SELECT @EnquiryId AS EnquiryId, @StudentName AS StudentName, @CourseId AS CourseId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));

        COMMIT TRAN;
        SELECT @EnquiryId AS EnquiryId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Enquiry_Update
    @EnquiryId bigint,
    @CourseId bigint,
    @StudentName nvarchar(150),
    @MobileNumber nvarchar(30),
    @AlternativeMobileNumber nvarchar(30) = NULL,
    @Email nvarchar(255),
    @Address nvarchar(500),
    @Remarks nvarchar(1000),
    @Status nvarchar(30),
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM dbo.Admissions WHERE AdmissionId = @EnquiryId AND StudentId IS NULL AND IsDeleted = 0)
            THROW 50042, 'Enquiry record not found.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Courses WHERE CourseId = @CourseId AND IsActive = 1 AND IsDeleted = 0)
            THROW 50041, 'Selected course is unavailable.', 1;

        UPDATE dbo.Admissions
        SET CourseId = @CourseId,
            ApplicantName = @StudentName,
            Phone = @MobileNumber,
            AlternativePhone = @AlternativeMobileNumber,
            Email = @Email,
            Address = @Address,
            Remarks = @Remarks,
            Status = @Status,
            UpdatedAt = SYSDATETIME(),
            UpdatedBy = @ActorUserId
        WHERE AdmissionId = @EnquiryId;

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, AfterJson)
        VALUES(@ActorUserId, N'Update', N'StudentEnquiry', CONVERT(nvarchar(100), @EnquiryId),
               (SELECT @EnquiryId AS EnquiryId, @StudentName AS StudentName, @Status AS Status FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));

        COMMIT TRAN;
        SELECT CAST(1 AS bit) AS Succeeded;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Enquiry_Delete
    @EnquiryId bigint,
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Admissions
    SET IsDeleted = 1, UpdatedAt = SYSDATETIME(), UpdatedBy = @ActorUserId
    WHERE AdmissionId = @EnquiryId AND StudentId IS NULL AND IsDeleted = 0;

    SELECT CAST(CASE WHEN @@ROWCOUNT > 0 THEN 1 ELSE 0 END AS bit) AS Succeeded;
END;
GO
GO

-- ============================================================================
-- SOURCE: 11_MenuAlignAndViewRegistration.sql
-- ============================================================================
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- 1. Align active pages in RBAC to the streamlined menu:
--    Dashboard, Student Enquiry, Student Registration, View Registration, Master Data, Role Management
UPDATE dbo.Pages
SET IsActive = 0, UpdatedAt = SYSDATETIME()
WHERE RoutePath IN (N'/courses', N'/attendance', N'/fees', N'/reports', N'/admissions');

UPDATE dbo.Pages
SET PageName = N'View Registration', SortOrder = 4, IsActive = 1, UpdatedAt = SYSDATETIME()
WHERE RoutePath = N'/students';

UPDATE dbo.Pages SET SortOrder = 1, IsActive = 1 WHERE RoutePath = N'/dashboard';
UPDATE dbo.Pages SET SortOrder = 2, IsActive = 1 WHERE RoutePath = N'/enquiries';
UPDATE dbo.Pages SET SortOrder = 3, IsActive = 1 WHERE RoutePath = N'/registration';
UPDATE dbo.Pages SET SortOrder = 5, IsActive = 1 WHERE RoutePath = N'/masters';
UPDATE dbo.Pages SET SortOrder = 6, IsActive = 1 WHERE RoutePath = N'/admin/roles';
GO

-- Update Role Management ordering helpers so matrix matches sidebar order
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
            WHEN N'/registration' THEN 3
            WHEN N'/students' THEN 4
            WHEN N'/masters' THEN 5
            WHEN N'/admin/roles' THEN 6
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
            WHEN N'/registration' THEN 3
            WHEN N'/students' THEN 4
            WHEN N'/masters' THEN 5
            WHEN N'/admin/roles' THEN 6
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
            WHEN N'/registration' THEN 3
            WHEN N'/students' THEN 4
            WHEN N'/masters' THEN 5
            WHEN N'/admin/roles' THEN 6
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

-- 2. Paginated View Registration procedure
CREATE OR ALTER PROCEDURE dbo.sp_Student_GetPaged
    @UserId bigint,
    @BranchId bigint = NULL,
    @Search nvarchar(150) = NULL,
    @Page int = 1,
    @PageSize int = 10
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsSuperAdmin bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0 AND r.RoleName = N'Super Admin' AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    IF @Page < 1 SET @Page = 1;
    IF @PageSize < 1 OR @PageSize > 100 SET @PageSize = 10;
    SET @Search = NULLIF(LTRIM(RTRIM(@Search)), N'');

    SELECT COUNT_BIG(*) AS TotalCount
    FROM dbo.Students s
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    WHERE s.IsDeleted = 0
      AND (@IsSuperAdmin = 1 OR s.BranchId = @BranchId)
      AND (
          @Search IS NULL
          OR s.RegistrationNumber LIKE N'%' + @Search + N'%'
          OR s.AdmissionNumber LIKE N'%' + @Search + N'%'
          OR s.FullName LIKE N'%' + @Search + N'%'
          OR s.Phone LIKE N'%' + @Search + N'%'
          OR s.Email LIKE N'%' + @Search + N'%'
          OR c.CourseName LIKE N'%' + @Search + N'%'
      );

    SELECT
        s.StudentId,
        s.AdmissionNumber,
        s.RegistrationNumber,
        s.FullName,
        s.Email,
        s.Phone,
        s.DateOfBirth,
        s.AdmissionDate,
        s.CourseFee,
        c.CourseName,
        c.CourseCode,
        s.IsActive,
        b.BranchName,
        s.CreatedAt
    FROM dbo.Students s
    JOIN dbo.Branches b ON b.BranchId = s.BranchId
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    WHERE s.IsDeleted = 0
      AND (@IsSuperAdmin = 1 OR s.BranchId = @BranchId)
      AND (
          @Search IS NULL
          OR s.RegistrationNumber LIKE N'%' + @Search + N'%'
          OR s.AdmissionNumber LIKE N'%' + @Search + N'%'
          OR s.FullName LIKE N'%' + @Search + N'%'
          OR s.Phone LIKE N'%' + @Search + N'%'
          OR s.Email LIKE N'%' + @Search + N'%'
          OR c.CourseName LIKE N'%' + @Search + N'%'
      )
    ORDER BY s.CreatedAt DESC, s.StudentId DESC
    OFFSET (@Page - 1) * @PageSize ROWS FETCH NEXT @PageSize ROWS ONLY;
END;
GO

-- 3. Full Student Admission Form record for Print Admission Form
CREATE OR ALTER PROCEDURE dbo.sp_Student_GetAdmissionForm
    @StudentId bigint,
    @UserId bigint,
    @BranchId bigint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsSuperAdmin bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0 AND r.RoleName = N'Super Admin' AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    SELECT TOP 1
        s.StudentId,
        s.AdmissionNumber,
        s.RegistrationNumber,
        s.Title,
        s.FullName,
        s.Relationship,
        s.FatherName,
        s.MotherName,
        s.Gender,
        s.DateOfBirth,
        s.Email,
        s.Phone,
        s.GuardianPhone,
        s.ProtectedAadhaar,
        s.LearningMode,
        s.HigherEducation,
        s.Category,
        s.Address,
        COALESCE(s.Country, N'India') AS Country,
        s.State,
        s.District,
        s.PinCode,
        s.SheetNo,
        s.RegisteredUnder,
        s.CourseFee,
        s.AdmissionDate,
        s.CreatedAt,
        b.BranchName,
        b.BranchCode,
        b.Address AS BranchAddress,
        b.Phone AS BranchPhone,
        c.CourseName,
        c.CourseCode,
        c.DurationMonths,
        bt.BatchName,
        s.PhotoData,
        s.PhotoContentType,
        s.SignatureData,
        s.SignatureContentType
    FROM dbo.Students s
    JOIN dbo.Branches b ON b.BranchId = s.BranchId
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    LEFT JOIN dbo.Batches bt ON bt.BatchId = s.BatchId
    WHERE s.StudentId = @StudentId
      AND s.IsDeleted = 0
      AND (@IsSuperAdmin = 1 OR s.BranchId = @BranchId);
END;
GO
GO

-- ============================================================================
-- SOURCE: 12_FixLoginLockout.sql
-- ============================================================================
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
GO

-- ============================================================================
-- SOURCE: 13_ViewEnquiryAndExports.sql
-- ============================================================================
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- 1. Register /enquiries/view (View Enquiry) and align page ordering
DECLARE @AdmissionsModuleId bigint = (SELECT TOP 1 ModuleId FROM dbo.Modules WHERE ModuleName = N'Admissions');
DECLARE @ViewEnquiryPageId bigint;
DECLARE @SuperAdminRoleId bigint = (SELECT TOP 1 RoleId FROM dbo.Roles WHERE RoleName = N'Super Admin' AND IsDeleted = 0);

IF @AdmissionsModuleId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Pages WHERE RoutePath = N'/enquiries/view')
    INSERT dbo.Pages(ModuleId, PageName, RoutePath, Icon, SortOrder)
    VALUES(@AdmissionsModuleId, N'View Enquiry', N'/enquiries/view', N'list', 1);

SELECT @ViewEnquiryPageId = PageId FROM dbo.Pages WHERE RoutePath = N'/enquiries/view';
IF @SuperAdminRoleId IS NOT NULL AND @ViewEnquiryPageId IS NOT NULL
BEGIN
    INSERT dbo.RolePermissions(RoleId, PageId, PermissionId, IsGranted)
    SELECT @SuperAdminRoleId, @ViewEnquiryPageId, pm.PermissionId, 1
    FROM dbo.Permissions pm
    WHERE pm.IsDeleted = 0
      AND NOT EXISTS (
          SELECT 1 FROM dbo.RolePermissions rp
          WHERE rp.RoleId = @SuperAdminRoleId AND rp.PageId = @ViewEnquiryPageId AND rp.PermissionId = pm.PermissionId
      );
END;

UPDATE dbo.Pages SET SortOrder = 1, IsActive = 1 WHERE RoutePath = N'/dashboard';
UPDATE dbo.Pages SET SortOrder = 2, IsActive = 1 WHERE RoutePath = N'/enquiries';
UPDATE dbo.Pages SET SortOrder = 3, IsActive = 1 WHERE RoutePath = N'/enquiries/view';
UPDATE dbo.Pages SET SortOrder = 4, IsActive = 1 WHERE RoutePath = N'/registration';
UPDATE dbo.Pages SET SortOrder = 5, IsActive = 1 WHERE RoutePath = N'/students';
UPDATE dbo.Pages SET SortOrder = 6, IsActive = 1 WHERE RoutePath = N'/masters';
UPDATE dbo.Pages SET SortOrder = 7, IsActive = 1 WHERE RoutePath = N'/admin/roles';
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
            WHEN N'/enquiries' THEN 2
            WHEN N'/enquiries/view' THEN 3
            WHEN N'/registration' THEN 4
            WHEN N'/students' THEN 5
            WHEN N'/masters' THEN 6
            WHEN N'/admin/roles' THEN 7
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
            WHEN N'/admin/roles' THEN 7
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
            WHEN N'/admin/roles' THEN 7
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

-- 2. Paginated Student Enquiry procedure
CREATE OR ALTER PROCEDURE dbo.sp_Enquiry_GetPaged
    @UserId bigint,
    @BranchId bigint = NULL,
    @Search nvarchar(150) = NULL,
    @Page int = 1,
    @PageSize int = 10
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsSuperAdmin bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0 AND r.RoleName = N'Super Admin' AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    IF @Page < 1 SET @Page = 1;
    IF @PageSize < 1 OR @PageSize > 100 SET @PageSize = 10;
    SET @Search = NULLIF(LTRIM(RTRIM(@Search)), N'');

    SELECT COUNT_BIG(*) AS TotalCount
    FROM dbo.Admissions a
    LEFT JOIN dbo.Courses c ON c.CourseId = a.CourseId
    WHERE a.IsDeleted = 0
      AND a.StudentId IS NULL
      AND (@IsSuperAdmin = 1 OR a.BranchId = @BranchId)
      AND (
          @Search IS NULL
          OR a.ApplicantName LIKE N'%' + @Search + N'%'
          OR a.Phone LIKE N'%' + @Search + N'%'
          OR a.AlternativePhone LIKE N'%' + @Search + N'%'
          OR a.Email LIKE N'%' + @Search + N'%'
          OR c.CourseName LIKE N'%' + @Search + N'%'
          OR a.Remarks LIKE N'%' + @Search + N'%'
      );

    SELECT
        a.AdmissionId AS EnquiryId,
        a.BranchId,
        b.BranchName,
        a.CourseId,
        c.CourseName,
        c.CourseCode,
        a.ApplicantName AS StudentName,
        a.Phone AS MobileNumber,
        a.AlternativePhone AS AlternativeMobileNumber,
        a.Email,
        a.Address,
        a.Remarks,
        a.Status,
        a.CreatedAt
    FROM dbo.Admissions a
    JOIN dbo.Branches b ON b.BranchId = a.BranchId
    LEFT JOIN dbo.Courses c ON c.CourseId = a.CourseId
    WHERE a.IsDeleted = 0
      AND a.StudentId IS NULL
      AND (@IsSuperAdmin = 1 OR a.BranchId = @BranchId)
      AND (
          @Search IS NULL
          OR a.ApplicantName LIKE N'%' + @Search + N'%'
          OR a.Phone LIKE N'%' + @Search + N'%'
          OR a.AlternativePhone LIKE N'%' + @Search + N'%'
          OR a.Email LIKE N'%' + @Search + N'%'
          OR c.CourseName LIKE N'%' + @Search + N'%'
          OR a.Remarks LIKE N'%' + @Search + N'%'
      )
    ORDER BY a.CreatedAt DESC, a.AdmissionId DESC
    OFFSET (@Page - 1) * @PageSize ROWS FETCH NEXT @PageSize ROWS ONLY;
END;
GO

-- 3. Full Student Registration export procedure (all matching rows)
CREATE OR ALTER PROCEDURE dbo.sp_Student_GetAllForExport
    @UserId bigint,
    @BranchId bigint = NULL,
    @Search nvarchar(150) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsSuperAdmin bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0 AND r.RoleName = N'Super Admin' AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    SET @Search = NULLIF(LTRIM(RTRIM(@Search)), N'');

    SELECT
        s.StudentId,
        s.RegistrationNumber,
        s.AdmissionNumber,
        s.Title,
        s.FullName,
        s.FatherName,
        s.MotherName,
        s.Gender,
        s.DateOfBirth,
        s.Email,
        s.Phone,
        s.GuardianPhone,
        c.CourseName,
        c.CourseCode,
        bt.BatchName,
        s.CourseFee,
        s.AdmissionDate,
        s.LearningMode,
        s.Category,
        s.RegisteredUnder,
        s.SheetNo,
        s.Address,
        s.District,
        s.State,
        COALESCE(s.Country, N'India') AS Country,
        s.PinCode,
        b.BranchName,
        s.IsActive,
        s.CreatedAt
    FROM dbo.Students s
    JOIN dbo.Branches b ON b.BranchId = s.BranchId
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    LEFT JOIN dbo.Batches bt ON bt.BatchId = s.BatchId
    WHERE s.IsDeleted = 0
      AND (@IsSuperAdmin = 1 OR s.BranchId = @BranchId)
      AND (
          @Search IS NULL
          OR s.RegistrationNumber LIKE N'%' + @Search + N'%'
          OR s.AdmissionNumber LIKE N'%' + @Search + N'%'
          OR s.FullName LIKE N'%' + @Search + N'%'
          OR s.Phone LIKE N'%' + @Search + N'%'
          OR s.Email LIKE N'%' + @Search + N'%'
          OR c.CourseName LIKE N'%' + @Search + N'%'
      )
    ORDER BY s.CreatedAt DESC, s.StudentId DESC;
END;
GO
GO

-- ============================================================================
-- SOURCE: 14_DashboardAnalytics.sql
-- ============================================================================
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Dashboard_GetAnalytics
    @UserId bigint,
    @BranchId bigint = NULL,
    @Year int = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @IsSuperAdmin bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur
        JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0
          AND r.RoleName = N'Super Admin' AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    DECLARE @CurrentDate date = CAST(SYSDATETIME() AS date);
    DECLARE @CurrentYear int = YEAR(@CurrentDate);
    DECLARE @CurrentMonth int = MONTH(@CurrentDate);
    DECLARE @SelectedYear int = COALESCE(@Year, @CurrentYear);

    -- 1. KPI Summary
    SELECT
        @SelectedYear AS SelectedYear,
        (SELECT COUNT_BIG(*) FROM dbo.Admissions a
         WHERE a.IsDeleted = 0 AND a.StudentId IS NULL
           AND (@IsSuperAdmin = 1 OR a.BranchId = @BranchId)) AS TotalEnquiries,
        (SELECT COUNT_BIG(*) FROM dbo.Admissions a
         WHERE a.IsDeleted = 0 AND a.StudentId IS NULL
           AND a.Status IN (N'Enquiry', N'Follow Up', N'Pending')
           AND (@IsSuperAdmin = 1 OR a.BranchId = @BranchId)) AS OpenEnquiries,
        (SELECT COUNT_BIG(*) FROM dbo.Students s
         WHERE s.IsDeleted = 0
           AND (@IsSuperAdmin = 1 OR s.BranchId = @BranchId)) AS TotalRegistrations,
        (SELECT COUNT_BIG(*) FROM dbo.Students s
         WHERE s.IsDeleted = 0
           AND YEAR(COALESCE(s.AdmissionDate, CAST(s.CreatedAt AS date))) = @CurrentYear
           AND MONTH(COALESCE(s.AdmissionDate, CAST(s.CreatedAt AS date))) = @CurrentMonth
           AND (@IsSuperAdmin = 1 OR s.BranchId = @BranchId)) AS MonthlyRegistrations,
        (SELECT COUNT_BIG(*) FROM dbo.Students s
         WHERE s.IsDeleted = 0
           AND YEAR(COALESCE(s.AdmissionDate, CAST(s.CreatedAt AS date))) = @SelectedYear
           AND (@IsSuperAdmin = 1 OR s.BranchId = @BranchId)) AS YearlyRegistrations,
        (SELECT COUNT_BIG(*) FROM dbo.Courses c
         WHERE c.IsDeleted = 0 AND c.IsActive = 1
           AND (@IsSuperAdmin = 1 OR c.BranchId = @BranchId OR c.BranchId IS NULL)) AS ActiveCourses,
        COALESCE((SELECT SUM(COALESCE(s.CourseFee, 0)) FROM dbo.Students s
         WHERE s.IsDeleted = 0
           AND YEAR(COALESCE(s.AdmissionDate, CAST(s.CreatedAt AS date))) = @CurrentYear
           AND MONTH(COALESCE(s.AdmissionDate, CAST(s.CreatedAt AS date))) = @CurrentMonth
           AND (@IsSuperAdmin = 1 OR s.BranchId = @BranchId)), 0) AS CurrentMonthCourseFee,
        COALESCE((SELECT SUM(COALESCE(s.CourseFee, 0)) FROM dbo.Students s
         WHERE s.IsDeleted = 0
           AND YEAR(COALESCE(s.AdmissionDate, CAST(s.CreatedAt AS date))) = @SelectedYear
           AND (@IsSuperAdmin = 1 OR s.BranchId = @BranchId)), 0) AS SelectedYearCourseFee,
        COALESCE((SELECT SUM(COALESCE(s.CourseFee, 0)) FROM dbo.Students s
         WHERE s.IsDeleted = 0
           AND (@IsSuperAdmin = 1 OR s.BranchId = @BranchId)), 0) AS TotalCourseFee;

    -- 2. Available Years
    SELECT YearNumber FROM (
        SELECT @CurrentYear AS YearNumber
        UNION
        SELECT DISTINCT YEAR(COALESCE(s.AdmissionDate, CAST(s.CreatedAt AS date))) AS YearNumber
        FROM dbo.Students s
        WHERE s.IsDeleted = 0 AND (@IsSuperAdmin = 1 OR s.BranchId = @BranchId)
        UNION
        SELECT DISTINCT YEAR(a.CreatedAt) AS YearNumber
        FROM dbo.Admissions a
        WHERE a.IsDeleted = 0 AND (@IsSuperAdmin = 1 OR a.BranchId = @BranchId)
    ) y
    ORDER BY YearNumber DESC;

    -- 3. Month-wise Totals for SelectedYear (Jan..Dec)
    ;WITH Months AS (
        SELECT 1 AS MonthNumber UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
        UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8
        UNION ALL SELECT 9 UNION ALL SELECT 10 UNION ALL SELECT 11 UNION ALL SELECT 12
    ),
    MonthlyStudents AS (
        SELECT
            MONTH(COALESCE(s.AdmissionDate, CAST(s.CreatedAt AS date))) AS MonthNumber,
            COUNT_BIG(*) AS RegistrationCount,
            COALESCE(SUM(COALESCE(s.CourseFee, 0)), 0) AS TotalCourseFee
        FROM dbo.Students s
        WHERE s.IsDeleted = 0
          AND YEAR(COALESCE(s.AdmissionDate, CAST(s.CreatedAt AS date))) = @SelectedYear
          AND (@IsSuperAdmin = 1 OR s.BranchId = @BranchId)
        GROUP BY MONTH(COALESCE(s.AdmissionDate, CAST(s.CreatedAt AS date)))
    ),
    MonthlyEnquiries AS (
        SELECT
            MONTH(a.CreatedAt) AS MonthNumber,
            COUNT_BIG(*) AS EnquiryCount
        FROM dbo.Admissions a
        WHERE a.IsDeleted = 0 AND a.StudentId IS NULL
          AND YEAR(a.CreatedAt) = @SelectedYear
          AND (@IsSuperAdmin = 1 OR a.BranchId = @BranchId)
        GROUP BY MONTH(a.CreatedAt)
    )
    SELECT
        m.MonthNumber,
        LEFT(DATENAME(MONTH, DATEFROMPARTS(@SelectedYear, m.MonthNumber, 1)), 3) AS MonthName,
        COALESCE(ms.RegistrationCount, 0) AS RegistrationCount,
        COALESCE(me.EnquiryCount, 0) AS EnquiryCount,
        COALESCE(ms.TotalCourseFee, 0) AS TotalCourseFee
    FROM Months m
    LEFT JOIN MonthlyStudents ms ON ms.MonthNumber = m.MonthNumber
    LEFT JOIN MonthlyEnquiries me ON me.MonthNumber = m.MonthNumber
    ORDER BY m.MonthNumber;

    -- 4. Year-wise Totals
    ;WITH AllYears AS (
        SELECT @CurrentYear AS YearNumber
        UNION
        SELECT DISTINCT YEAR(COALESCE(s.AdmissionDate, CAST(s.CreatedAt AS date)))
        FROM dbo.Students s
        WHERE s.IsDeleted = 0 AND (@IsSuperAdmin = 1 OR s.BranchId = @BranchId)
        UNION
        SELECT DISTINCT YEAR(a.CreatedAt)
        FROM dbo.Admissions a
        WHERE a.IsDeleted = 0 AND (@IsSuperAdmin = 1 OR a.BranchId = @BranchId)
    ),
    YearlyStudents AS (
        SELECT
            YEAR(COALESCE(s.AdmissionDate, CAST(s.CreatedAt AS date))) AS YearNumber,
            COUNT_BIG(*) AS RegistrationCount,
            COALESCE(SUM(COALESCE(s.CourseFee, 0)), 0) AS TotalCourseFee
        FROM dbo.Students s
        WHERE s.IsDeleted = 0 AND (@IsSuperAdmin = 1 OR s.BranchId = @BranchId)
        GROUP BY YEAR(COALESCE(s.AdmissionDate, CAST(s.CreatedAt AS date)))
    ),
    YearlyEnquiries AS (
        SELECT
            YEAR(a.CreatedAt) AS YearNumber,
            COUNT_BIG(*) AS EnquiryCount
        FROM dbo.Admissions a
        WHERE a.IsDeleted = 0 AND a.StudentId IS NULL
          AND (@IsSuperAdmin = 1 OR a.BranchId = @BranchId)
        GROUP BY YEAR(a.CreatedAt)
    )
    SELECT
        y.YearNumber,
        COALESCE(ys.RegistrationCount, 0) AS RegistrationCount,
        COALESCE(ye.EnquiryCount, 0) AS EnquiryCount,
        COALESCE(ys.TotalCourseFee, 0) AS TotalCourseFee
    FROM AllYears y
    LEFT JOIN YearlyStudents ys ON ys.YearNumber = y.YearNumber
    LEFT JOIN YearlyEnquiries ye ON ye.YearNumber = y.YearNumber
    ORDER BY y.YearNumber DESC;

    -- 5. Monthly Registrations Course-wise for SelectedYear
    SELECT
        MONTH(COALESCE(s.AdmissionDate, CAST(s.CreatedAt AS date))) AS MonthNumber,
        c.CourseId,
        c.CourseName,
        c.CourseCode,
        COUNT_BIG(*) AS RegistrationCount,
        COALESCE(SUM(COALESCE(s.CourseFee, 0)), 0) AS CourseFeeTotal
    FROM dbo.Students s
    JOIN dbo.Courses c ON c.CourseId = s.CourseId
    WHERE s.IsDeleted = 0
      AND YEAR(COALESCE(s.AdmissionDate, CAST(s.CreatedAt AS date))) = @SelectedYear
      AND (@IsSuperAdmin = 1 OR s.BranchId = @BranchId)
    GROUP BY MONTH(COALESCE(s.AdmissionDate, CAST(s.CreatedAt AS date))), c.CourseId, c.CourseName, c.CourseCode
    ORDER BY MonthNumber, RegistrationCount DESC, c.CourseName;

    -- 6. Most Sale Course (ranked by registrations then course fee)
    SELECT
        c.CourseId,
        c.CourseName,
        c.CourseCode,
        COUNT_BIG(s.StudentId) AS RegistrationCount,
        COALESCE(SUM(COALESCE(s.CourseFee, 0)), 0) AS TotalCourseFee
    FROM dbo.Courses c
    LEFT JOIN dbo.Students s ON s.CourseId = c.CourseId
        AND s.IsDeleted = 0
        AND (@IsSuperAdmin = 1 OR s.BranchId = @BranchId)
    WHERE c.IsDeleted = 0
      AND (@IsSuperAdmin = 1 OR c.BranchId = @BranchId OR c.BranchId IS NULL)
    GROUP BY c.CourseId, c.CourseName, c.CourseCode
    ORDER BY RegistrationCount DESC, TotalCourseFee DESC, c.CourseName;
END;
GO
GO

-- ============================================================================
-- SOURCE: 15_FranchiseAndStaffHierarchy.sql
-- ============================================================================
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
GO

-- ============================================================================
-- SOURCE: 16_ConsolidateRoleManagement.sql
-- ============================================================================
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Deactivate separate /users page and consolidate into /admin/roles (Role Management)
UPDATE dbo.Pages
SET IsActive = 0, UpdatedAt = SYSDATETIME()
WHERE RoutePath = N'/users';

UPDATE dbo.Pages SET SortOrder = 1, IsActive = 1 WHERE RoutePath = N'/dashboard';
UPDATE dbo.Pages SET SortOrder = 2, IsActive = 1 WHERE RoutePath = N'/enquiries';
UPDATE dbo.Pages SET SortOrder = 3, IsActive = 1 WHERE RoutePath = N'/enquiries/view';
UPDATE dbo.Pages SET SortOrder = 4, IsActive = 1 WHERE RoutePath = N'/registration';
UPDATE dbo.Pages SET SortOrder = 5, IsActive = 1 WHERE RoutePath = N'/students';
UPDATE dbo.Pages SET SortOrder = 6, IsActive = 1 WHERE RoutePath = N'/masters';
UPDATE dbo.Pages SET SortOrder = 7, IsActive = 1 WHERE RoutePath = N'/admin/roles';

DECLARE @RoleAdminPageId bigint = (SELECT TOP 1 PageId FROM dbo.Pages WHERE RoutePath = N'/admin/roles' AND IsDeleted = 0);
DECLARE @AdminRoleId bigint = (SELECT TOP 1 RoleId FROM dbo.Roles WHERE RoleName = N'Admin' AND IsDeleted = 0);
DECLARE @FranchiseOwnerRoleId bigint = (SELECT TOP 1 RoleId FROM dbo.Roles WHERE RoleName = N'Franchise Owner' AND IsDeleted = 0);

IF @RoleAdminPageId IS NOT NULL
BEGIN
    INSERT dbo.RolePermissions(RoleId, PageId, PermissionId, IsGranted)
    SELECT r.RoleId, @RoleAdminPageId, pm.PermissionId, 1
    FROM dbo.Roles r
    JOIN dbo.Permissions pm ON pm.IsDeleted = 0 AND pm.PermissionName IN (N'View', N'Add', N'Edit')
    WHERE r.RoleId IN (@AdminRoleId, @FranchiseOwnerRoleId)
      AND NOT EXISTS (
          SELECT 1 FROM dbo.RolePermissions rp
          WHERE rp.RoleId = r.RoleId AND rp.PageId = @RoleAdminPageId AND rp.PermissionId = pm.PermissionId
      );
END;
GO
GO

-- ============================================================================
-- SOURCE: 17_FranchiseBranchAndDocument.sql
-- ============================================================================
GO

-- 1. Add documentation storage columns to dbo.Franchises if missing
IF COL_LENGTH('dbo.Franchises', 'DocumentFileName') IS NULL
    ALTER TABLE dbo.Franchises ADD DocumentFileName nvarchar(255) NULL;
GO
IF COL_LENGTH('dbo.Franchises', 'DocumentContentType') IS NULL
    ALTER TABLE dbo.Franchises ADD DocumentContentType nvarchar(100) NULL;
GO
IF COL_LENGTH('dbo.Franchises', 'DocumentData') IS NULL
    ALTER TABLE dbo.Franchises ADD DocumentData varbinary(max) NULL;
GO

-- 2. Atomic procedure to create Franchise + New Branch + Owner User + Assigned Roles
CREATE OR ALTER PROCEDURE dbo.sp_Franchise_CreateWithBranchAndOwner
    @FullName nvarchar(150),
    @UserName nvarchar(100),
    @Email nvarchar(255) = NULL,
    @PasswordHash nvarchar(500),
    @IsActive bit = 1,
    @RoleIdsJson nvarchar(max) = N'[]',
    @BranchName nvarchar(150),
    @BranchCode nvarchar(30),
    @BranchAddress nvarchar(500) = NULL,
    @BranchCity nvarchar(100) = NULL,
    @BranchPhone nvarchar(30) = NULL,
    @BranchEmail nvarchar(255) = NULL,
    @DocumentFileName nvarchar(255),
    @DocumentContentType nvarchar(100),
    @DocumentData varbinary(max),
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRAN;

        IF EXISTS (SELECT 1 FROM dbo.Users WHERE UserName = @UserName AND IsDeleted = 0)
            THROW 50006, 'A user with this username already exists.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Branches WHERE BranchCode = @BranchCode AND IsDeleted = 0)
           OR EXISTS (SELECT 1 FROM dbo.Franchises WHERE FranchiseCode = @BranchCode AND IsDeleted = 0)
            THROW 50025, 'A branch / franchise with this code already exists.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Branches WHERE BranchName = @BranchName AND IsDeleted = 0)
            THROW 50026, 'A branch with this name already exists.', 1;

        INSERT dbo.Franchises(
            FranchiseName, FranchiseCode, OwnerUserId, IsActive,
            DocumentFileName, DocumentContentType, DocumentData, CreatedBy)
        VALUES(
            @BranchName, @BranchCode, NULL, @IsActive,
            @DocumentFileName, @DocumentContentType, @DocumentData, @ActorUserId);
        DECLARE @NewFranchiseId bigint = SCOPE_IDENTITY();

        INSERT dbo.Branches(
            FranchiseId, BranchName, BranchCode, Address, City, Phone, Email, IsActive, CreatedBy)
        VALUES(
            @NewFranchiseId, @BranchName, @BranchCode, @BranchAddress, @BranchCity, @BranchPhone, @BranchEmail, @IsActive, @ActorUserId);
        DECLARE @NewBranchId bigint = SCOPE_IDENTITY();

        INSERT dbo.Users(BranchId, FullName, Email, UserName, PasswordHash, IsActive, CreatedBy)
        VALUES(@NewBranchId, @FullName, @Email, @UserName, @PasswordHash, @IsActive, @ActorUserId);
        DECLARE @NewUserId bigint = SCOPE_IDENTITY();

        UPDATE dbo.Franchises
        SET OwnerUserId = @NewUserId,
            UpdatedAt = SYSDATETIME(),
            UpdatedBy = @ActorUserId
        WHERE FranchiseId = @NewFranchiseId;

        INSERT dbo.UserRoles(UserId, RoleId, BranchId, IsDeleted, CreatedBy)
        SELECT DISTINCT @NewUserId, r.RoleId, NULL, 0, @ActorUserId
        FROM OPENJSON(@RoleIdsJson) WITH (RoleId bigint '$') j
        JOIN dbo.Roles r ON r.RoleId = j.RoleId AND r.IsDeleted = 0;

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, BranchId, AfterJson)
        VALUES(
            @ActorUserId, N'Create', N'FranchiseBranchUser', CONVERT(nvarchar(100), @NewUserId), @NewBranchId,
            (SELECT @NewUserId AS UserId, @UserName AS UserName, @NewBranchId AS BranchId, @NewFranchiseId AS FranchiseId,
                    @BranchName AS BranchName, @BranchCode AS BranchCode, @DocumentFileName AS DocumentFileName
             FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));

        COMMIT TRAN;

        SELECT @NewUserId AS UserId, @NewBranchId AS BranchId, @NewFranchiseId AS FranchiseId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

-- 3. Update sp_User_GetAllForRbac to include Franchise document indicator and BranchCode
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
        b.BranchCode,
        f.FranchiseId,
        f.DocumentFileName AS FranchiseDocumentName,
        CAST(CASE WHEN f.DocumentData IS NOT NULL THEN 1 ELSE 0 END AS bit) AS HasFranchiseDocument,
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
    LEFT JOIN dbo.Branches b ON b.BranchId = u.BranchId AND b.IsDeleted = 0
    LEFT JOIN dbo.Franchises f ON f.FranchiseId = b.FranchiseId AND f.IsDeleted = 0
    WHERE u.IsDeleted = 0
    ORDER BY u.UserId;
END;
GO

-- 4. Retrieve combined franchise PDF document by BranchId
CREATE OR ALTER PROCEDURE dbo.sp_Franchise_GetDocumentByBranchId
    @BranchId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1
        f.FranchiseId,
        f.FranchiseName,
        f.FranchiseCode,
        f.OwnerUserId,
        b.BranchId,
        f.DocumentFileName,
        f.DocumentContentType,
        f.DocumentData
    FROM dbo.Branches b
    JOIN dbo.Franchises f ON f.FranchiseId = b.FranchiseId AND f.IsDeleted = 0
    WHERE b.BranchId = @BranchId
      AND b.IsDeleted = 0
      AND f.DocumentData IS NOT NULL;
END;
GO
GO

-- ============================================================================
-- SOURCE: 18_OptionalRegistrationNumber.sql
-- ============================================================================
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Student_Register
    @BranchId bigint,
    @CreatedBy bigint,
    @CourseId bigint,
    @BatchId bigint = NULL,
    @RegistrationNumber nvarchar(50) = NULL,
    @Title nvarchar(10),
    @ApplicantName nvarchar(150),
    @Relationship nvarchar(40),
    @FatherName nvarchar(150),
    @MotherName nvarchar(150),
    @Gender nvarchar(20),
    @DateOfBirth date,
    @RegisteredUnder nvarchar(150),
    @PasswordHash nvarchar(500),
    @CourseFee decimal(18,2),
    @AdmissionDate date,
    @Email nvarchar(255),
    @Mobile nvarchar(30),
    @GuardianPhone nvarchar(30),
    @ProtectedAadhaar nvarchar(max),
    @LearningMode nvarchar(30),
    @HigherEducation nvarchar(100),
    @Category nvarchar(50),
    @QualificationDocumentData varbinary(max) = NULL,
    @QualificationDocumentContentType nvarchar(100) = NULL,
    @PhotoData varbinary(max) = NULL,
    @PhotoContentType nvarchar(100) = NULL,
    @SignatureData varbinary(max) = NULL,
    @SignatureContentType nvarchar(100) = NULL,
    @Address nvarchar(500),
    @Country nvarchar(100) = N'India',
    @State nvarchar(100),
    @District nvarchar(100),
    @PinCode nvarchar(10),
    @SheetNo nvarchar(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;

        SET @RegistrationNumber = NULLIF(LTRIM(RTRIM(@RegistrationNumber)), N'');
        IF @RegistrationNumber IS NOT NULL
           AND EXISTS (SELECT 1 FROM dbo.Students WHERE RegistrationNumber = @RegistrationNumber AND IsDeleted = 0)
            THROW 50013, 'This registration number (Redg No.) already exists.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Branches WHERE BranchId = @BranchId AND IsActive = 1 AND IsDeleted = 0)
            THROW 50009, 'Selected branch is unavailable.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.Courses WHERE CourseId = @CourseId AND IsActive = 1 AND IsDeleted = 0
                       AND (BranchId = @BranchId OR BranchId IS NULL))
            THROW 50010, 'Selected course is unavailable for this branch.', 1;
        IF @BatchId IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.Batches WHERE BatchId = @BatchId AND CourseId = @CourseId AND IsActive = 1 AND IsDeleted = 0
              AND (BranchId = @BranchId OR BranchId IS NULL)
        )
            THROW 50011, 'Selected batch is unavailable for this course and branch.', 1;

        DECLARE @AdmissionNumber nvarchar(50) =
            N'GA-' + CONVERT(nvarchar(4), YEAR(SYSDATETIME())) + N'-' +
            RIGHT(N'000000' + CONVERT(nvarchar(20), NEXT VALUE FOR dbo.StudentRegistrationSequence), 6);

        INSERT dbo.Students(
            BranchId, AdmissionNumber, RegistrationNumber, FullName, Email, Phone, DateOfBirth, IsActive,
            CreatedBy, Title, Relationship, FatherName, MotherName, Gender, GuardianPhone,
            ProtectedAadhaar, LearningMode, HigherEducation, Category, Address, Country, State, District,
            PinCode, SheetNo, RegisteredUnder, PasswordHash, CourseId, BatchId, CourseFee,
            AdmissionDate, QualificationDocumentData, QualificationDocumentContentType,
            PhotoData, PhotoContentType, SignatureData, SignatureContentType
        )
        VALUES(
            @BranchId, @AdmissionNumber, @RegistrationNumber, @ApplicantName, @Email, @Mobile, @DateOfBirth, 1,
            @CreatedBy, @Title, @Relationship, @FatherName, @MotherName, @Gender, @GuardianPhone,
            @ProtectedAadhaar, @LearningMode, @HigherEducation, @Category, @Address, COALESCE(NULLIF(LTRIM(RTRIM(@Country)), N''), N'India'),
            @State, @District, @PinCode, @SheetNo, @RegisteredUnder, @PasswordHash, @CourseId, @BatchId, @CourseFee,
            @AdmissionDate, @QualificationDocumentData, @QualificationDocumentContentType,
            @PhotoData, @PhotoContentType, @SignatureData, @SignatureContentType
        );
        DECLARE @StudentId bigint = SCOPE_IDENTITY();

        INSERT dbo.Admissions(BranchId, StudentId, CourseId, ApplicantName, Email, Phone, Status, CreatedBy, RegistrationFee)
        VALUES(@BranchId, @StudentId, @CourseId, @ApplicantName, @Email, @Mobile, N'Admitted', @CreatedBy, @CourseFee);

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, BranchId, AfterJson)
        VALUES(@CreatedBy, N'Register', N'Student', CONVERT(nvarchar(100), @StudentId), @BranchId,
               (SELECT @StudentId AS StudentId, @AdmissionNumber AS AdmissionNumber, @RegistrationNumber AS RegistrationNumber, @CourseId AS CourseId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));

        COMMIT TRAN;
        SELECT @StudentId AS StudentId, @AdmissionNumber AS AdmissionNumber, @RegistrationNumber AS RegistrationNumber;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO
GO

-- ============================================================================
-- SOURCE: 19_OptionalStudentPassword.sql
-- ============================================================================
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Student_Register
    @BranchId bigint,
    @CreatedBy bigint,
    @CourseId bigint,
    @BatchId bigint = NULL,
    @RegistrationNumber nvarchar(50) = NULL,
    @Title nvarchar(10),
    @ApplicantName nvarchar(150),
    @Relationship nvarchar(40),
    @FatherName nvarchar(150),
    @MotherName nvarchar(150),
    @Gender nvarchar(20),
    @DateOfBirth date,
    @RegisteredUnder nvarchar(150),
    @PasswordHash nvarchar(500) = NULL,
    @CourseFee decimal(18,2),
    @AdmissionDate date,
    @Email nvarchar(255),
    @Mobile nvarchar(30),
    @GuardianPhone nvarchar(30),
    @ProtectedAadhaar nvarchar(max),
    @LearningMode nvarchar(30),
    @HigherEducation nvarchar(100),
    @Category nvarchar(50),
    @QualificationDocumentData varbinary(max) = NULL,
    @QualificationDocumentContentType nvarchar(100) = NULL,
    @PhotoData varbinary(max) = NULL,
    @PhotoContentType nvarchar(100) = NULL,
    @SignatureData varbinary(max) = NULL,
    @SignatureContentType nvarchar(100) = NULL,
    @Address nvarchar(500),
    @Country nvarchar(100) = N'India',
    @State nvarchar(100),
    @District nvarchar(100),
    @PinCode nvarchar(10),
    @SheetNo nvarchar(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;

        SET @RegistrationNumber = NULLIF(LTRIM(RTRIM(@RegistrationNumber)), N'');
        IF @RegistrationNumber IS NOT NULL
           AND EXISTS (SELECT 1 FROM dbo.Students WHERE RegistrationNumber = @RegistrationNumber AND IsDeleted = 0)
            THROW 50013, 'This registration number (Redg No.) already exists.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Branches WHERE BranchId = @BranchId AND IsActive = 1 AND IsDeleted = 0)
            THROW 50009, 'Selected branch is unavailable.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.Courses WHERE CourseId = @CourseId AND IsActive = 1 AND IsDeleted = 0
                       AND (BranchId = @BranchId OR BranchId IS NULL))
            THROW 50010, 'Selected course is unavailable for this branch.', 1;
        IF @BatchId IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.Batches WHERE BatchId = @BatchId AND CourseId = @CourseId AND IsActive = 1 AND IsDeleted = 0
              AND (BranchId = @BranchId OR BranchId IS NULL)
        )
            THROW 50011, 'Selected batch is unavailable for this course and branch.', 1;

        DECLARE @AdmissionNumber nvarchar(50) =
            N'GA-' + CONVERT(nvarchar(4), YEAR(SYSDATETIME())) + N'-' +
            RIGHT(N'000000' + CONVERT(nvarchar(20), NEXT VALUE FOR dbo.StudentRegistrationSequence), 6);

        INSERT dbo.Students(
            BranchId, AdmissionNumber, RegistrationNumber, FullName, Email, Phone, DateOfBirth, IsActive,
            CreatedBy, Title, Relationship, FatherName, MotherName, Gender, GuardianPhone,
            ProtectedAadhaar, LearningMode, HigherEducation, Category, Address, Country, State, District,
            PinCode, SheetNo, RegisteredUnder, PasswordHash, CourseId, BatchId, CourseFee,
            AdmissionDate, QualificationDocumentData, QualificationDocumentContentType,
            PhotoData, PhotoContentType, SignatureData, SignatureContentType
        )
        VALUES(
            @BranchId, @AdmissionNumber, @RegistrationNumber, @ApplicantName, @Email, @Mobile, @DateOfBirth, 1,
            @CreatedBy, @Title, @Relationship, @FatherName, @MotherName, @Gender, @GuardianPhone,
            @ProtectedAadhaar, @LearningMode, @HigherEducation, @Category, @Address, COALESCE(NULLIF(LTRIM(RTRIM(@Country)), N''), N'India'),
            @State, @District, @PinCode, @SheetNo, @RegisteredUnder, @PasswordHash, @CourseId, @BatchId, @CourseFee,
            @AdmissionDate, @QualificationDocumentData, @QualificationDocumentContentType,
            @PhotoData, @PhotoContentType, @SignatureData, @SignatureContentType
        );
        DECLARE @StudentId bigint = SCOPE_IDENTITY();

        INSERT dbo.Admissions(BranchId, StudentId, CourseId, ApplicantName, Email, Phone, Status, CreatedBy, RegistrationFee)
        VALUES(@BranchId, @StudentId, @CourseId, @ApplicantName, @Email, @Mobile, N'Admitted', @CreatedBy, @CourseFee);

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, BranchId, AfterJson)
        VALUES(@CreatedBy, N'Register', N'Student', CONVERT(nvarchar(100), @StudentId), @BranchId,
               (SELECT @StudentId AS StudentId, @AdmissionNumber AS AdmissionNumber, @RegistrationNumber AS RegistrationNumber, @CourseId AS CourseId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));

        COMMIT TRAN;
        SELECT @StudentId AS StudentId, @AdmissionNumber AS AdmissionNumber, @RegistrationNumber AS RegistrationNumber;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO
GO

-- ============================================================================
-- SOURCE: 20_CertificateRequests.sql
-- ============================================================================
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- 1. Certificate sequence & table
IF OBJECT_ID('dbo.CertificateNumberSequence', 'SO') IS NULL
    CREATE SEQUENCE dbo.CertificateNumberSequence AS bigint START WITH 100001 INCREMENT BY 1;
GO

IF OBJECT_ID('dbo.CertificateRequests', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.CertificateRequests
    (
        CertificateRequestId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        StudentId bigint NOT NULL CONSTRAINT FK_CertificateRequests_Students REFERENCES dbo.Students(StudentId),
        BranchId bigint NOT NULL CONSTRAINT FK_CertificateRequests_Branches REFERENCES dbo.Branches(BranchId),
        Status nvarchar(30) NOT NULL CONSTRAINT DF_CertificateRequests_Status DEFAULT N'Pending',
        CertificateNumber nvarchar(60) NULL,
        Remarks nvarchar(500) NULL,
        RequestedByUserId bigint NOT NULL CONSTRAINT FK_CertificateRequests_RequestedBy REFERENCES dbo.Users(UserId),
        RequestedAt datetime2 NOT NULL CONSTRAINT DF_CertificateRequests_RequestedAt DEFAULT SYSUTCDATETIME(),
        ApprovedByUserId bigint NULL CONSTRAINT FK_CertificateRequests_ApprovedBy REFERENCES dbo.Users(UserId),
        ApprovedAt datetime2 NULL,
        CertificateSource nvarchar(20) NULL,
        CertificateFileName nvarchar(255) NULL,
        CertificateContentType nvarchar(100) NULL,
        CertificateData varbinary(max) NULL,
        IssuedByUserId bigint NULL CONSTRAINT FK_CertificateRequests_IssuedBy REFERENCES dbo.Users(UserId),
        IssuedAt datetime2 NULL,
        IsDeleted bit NOT NULL CONSTRAINT DF_CertificateRequests_IsDeleted DEFAULT 0
    );
END;
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'UX_CertificateRequests_ActiveStudent'
      AND object_id = OBJECT_ID('dbo.CertificateRequests')
)
BEGIN
    CREATE UNIQUE INDEX UX_CertificateRequests_ActiveStudent
        ON dbo.CertificateRequests(StudentId)
        WHERE IsDeleted = 0 AND Status <> N'Rejected';
END;
GO

-- 2. Update sp_Student_GetPaged to include latest CertificateRequest status & let Admin see all branches
CREATE OR ALTER PROCEDURE dbo.sp_Student_GetPaged
    @UserId bigint,
    @BranchId bigint = NULL,
    @Search nvarchar(150) = NULL,
    @Page int = 1,
    @PageSize int = 10
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsGlobalViewer bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0
          AND r.RoleName IN (N'Super Admin', N'Admin')
          AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    IF @Page < 1 SET @Page = 1;
    IF @PageSize < 1 OR @PageSize > 100 SET @PageSize = 10;
    SET @Search = NULLIF(LTRIM(RTRIM(@Search)), N'');

    SELECT COUNT_BIG(*) AS TotalCount
    FROM dbo.Students s
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    WHERE s.IsDeleted = 0
      AND (@IsGlobalViewer = 1 OR s.BranchId = @BranchId)
      AND (
          @Search IS NULL
          OR s.RegistrationNumber LIKE N'%' + @Search + N'%'
          OR s.AdmissionNumber LIKE N'%' + @Search + N'%'
          OR s.FullName LIKE N'%' + @Search + N'%'
          OR s.Phone LIKE N'%' + @Search + N'%'
          OR s.Email LIKE N'%' + @Search + N'%'
          OR c.CourseName LIKE N'%' + @Search + N'%'
      );

    SELECT
        s.StudentId,
        s.AdmissionNumber,
        s.RegistrationNumber,
        s.FullName,
        s.Email,
        s.Phone,
        s.DateOfBirth,
        s.AdmissionDate,
        s.CourseFee,
        c.CourseName,
        c.CourseCode,
        s.IsActive,
        b.BranchName,
        s.CreatedAt,
        cr.CertificateRequestId,
        cr.Status AS CertificateStatus,
        cr.CertificateNumber,
        cr.CertificateSource,
        cr.CertificateFileName
    FROM dbo.Students s
    JOIN dbo.Branches b ON b.BranchId = s.BranchId
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    OUTER APPLY (
        SELECT TOP 1
            r.CertificateRequestId,
            r.Status,
            r.CertificateNumber,
            r.CertificateSource,
            r.CertificateFileName
        FROM dbo.CertificateRequests r
        WHERE r.StudentId = s.StudentId AND r.IsDeleted = 0
        ORDER BY r.CertificateRequestId DESC
    ) cr
    WHERE s.IsDeleted = 0
      AND (@IsGlobalViewer = 1 OR s.BranchId = @BranchId)
      AND (
          @Search IS NULL
          OR s.RegistrationNumber LIKE N'%' + @Search + N'%'
          OR s.AdmissionNumber LIKE N'%' + @Search + N'%'
          OR s.FullName LIKE N'%' + @Search + N'%'
          OR s.Phone LIKE N'%' + @Search + N'%'
          OR s.Email LIKE N'%' + @Search + N'%'
          OR c.CourseName LIKE N'%' + @Search + N'%'
      )
    ORDER BY s.CreatedAt DESC, s.StudentId DESC
    OFFSET (@Page - 1) * @PageSize ROWS FETCH NEXT @PageSize ROWS ONLY;
END;
GO

-- 3. Allow Admin to open admission form / ID card across branches as well
CREATE OR ALTER PROCEDURE dbo.sp_Student_GetAdmissionForm
    @StudentId bigint,
    @UserId bigint,
    @BranchId bigint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsGlobalViewer bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0
          AND r.RoleName IN (N'Super Admin', N'Admin')
          AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    SELECT TOP 1
        s.StudentId,
        s.AdmissionNumber,
        s.RegistrationNumber,
        s.Title,
        s.FullName,
        s.Relationship,
        s.FatherName,
        s.MotherName,
        s.Gender,
        s.DateOfBirth,
        s.Email,
        s.Phone,
        s.GuardianPhone,
        s.ProtectedAadhaar,
        s.LearningMode,
        s.HigherEducation,
        s.Category,
        s.Address,
        COALESCE(s.Country, N'India') AS Country,
        s.State,
        s.District,
        s.PinCode,
        s.SheetNo,
        s.RegisteredUnder,
        s.CourseFee,
        s.AdmissionDate,
        s.CreatedAt,
        b.BranchName,
        b.BranchCode,
        b.Address AS BranchAddress,
        b.Phone AS BranchPhone,
        c.CourseName,
        c.CourseCode,
        c.DurationMonths,
        bt.BatchName,
        s.PhotoData,
        s.PhotoContentType,
        s.SignatureData,
        s.SignatureContentType
    FROM dbo.Students s
    JOIN dbo.Branches b ON b.BranchId = s.BranchId
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    LEFT JOIN dbo.Batches bt ON bt.BatchId = s.BatchId
    WHERE s.StudentId = @StudentId
      AND s.IsDeleted = 0
      AND (@IsGlobalViewer = 1 OR s.BranchId = @BranchId);
END;
GO

-- 4. Request certificate for a registered student
CREATE OR ALTER PROCEDURE dbo.sp_Certificate_Request
    @StudentId bigint,
    @ActorUserId bigint,
    @ActorBranchId bigint = NULL,
    @IsGlobalActor bit = 0,
    @Remarks nvarchar(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRAN;

        DECLARE @StudentBranchId bigint;
        SELECT TOP 1 @StudentBranchId = s.BranchId
        FROM dbo.Students s
        WHERE s.StudentId = @StudentId
          AND s.IsDeleted = 0
          AND (@IsGlobalActor = 1 OR s.BranchId = @ActorBranchId);

        IF @StudentBranchId IS NULL
            THROW 50030, 'Student record not found in your branch scope.', 1;

        IF EXISTS (
            SELECT 1 FROM dbo.CertificateRequests
            WHERE StudentId = @StudentId AND IsDeleted = 0 AND Status <> N'Rejected'
        )
            THROW 50031, 'A certificate request already exists for this student.', 1;

        INSERT dbo.CertificateRequests(StudentId, BranchId, Status, Remarks, RequestedByUserId)
        VALUES(@StudentId, @StudentBranchId, N'Pending', NULLIF(LTRIM(RTRIM(@Remarks)), N''), @ActorUserId);

        DECLARE @RequestId bigint = SCOPE_IDENTITY();

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, BranchId, AfterJson)
        VALUES(@ActorUserId, N'Create', N'CertificateRequest', CONVERT(nvarchar(100), @RequestId), @StudentBranchId,
               (SELECT @RequestId AS CertificateRequestId, @StudentId AS StudentId, N'Pending' AS Status FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));

        COMMIT TRAN;
        SELECT @RequestId AS CertificateRequestId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

-- 5. List certificate requests
CREATE OR ALTER PROCEDURE dbo.sp_Certificate_GetRequests
    @ActorUserId bigint,
    @ActorBranchId bigint = NULL,
    @IsGlobalActor bit = 0,
    @Status nvarchar(30) = NULL,
    @Search nvarchar(150) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @Status = NULLIF(LTRIM(RTRIM(@Status)), N'');
    SET @Search = NULLIF(LTRIM(RTRIM(@Search)), N'');

    SELECT
        cr.CertificateRequestId,
        cr.StudentId,
        cr.BranchId,
        s.AdmissionNumber,
        s.RegistrationNumber,
        s.FullName AS StudentName,
        s.Phone,
        c.CourseName,
        c.CourseCode,
        b.BranchName,
        b.BranchCode,
        cr.Status,
        cr.CertificateNumber,
        cr.Remarks,
        cr.RequestedAt,
        req.FullName AS RequestedByName,
        cr.ApprovedAt,
        app.FullName AS ApprovedByName,
        cr.CertificateSource,
        cr.CertificateFileName,
        cr.IssuedAt,
        iss.FullName AS IssuedByName,
        CAST(CASE WHEN cr.CertificateData IS NOT NULL THEN 1 ELSE 0 END AS bit) AS HasCertificateFile
    FROM dbo.CertificateRequests cr
    JOIN dbo.Students s ON s.StudentId = cr.StudentId AND s.IsDeleted = 0
    JOIN dbo.Branches b ON b.BranchId = cr.BranchId AND b.IsDeleted = 0
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    JOIN dbo.Users req ON req.UserId = cr.RequestedByUserId
    LEFT JOIN dbo.Users app ON app.UserId = cr.ApprovedByUserId
    LEFT JOIN dbo.Users iss ON iss.UserId = cr.IssuedByUserId
    WHERE cr.IsDeleted = 0
      AND (@IsGlobalActor = 1 OR cr.BranchId = @ActorBranchId)
      AND (@Status IS NULL OR cr.Status = @Status)
      AND (
          @Search IS NULL
          OR s.FullName LIKE N'%' + @Search + N'%'
          OR s.AdmissionNumber LIKE N'%' + @Search + N'%'
          OR s.RegistrationNumber LIKE N'%' + @Search + N'%'
          OR cr.CertificateNumber LIKE N'%' + @Search + N'%'
          OR b.BranchName LIKE N'%' + @Search + N'%'
      )
    ORDER BY
        CASE cr.Status
            WHEN N'Pending' THEN 1
            WHEN N'Approved' THEN 2
            WHEN N'Issued' THEN 3
            ELSE 4
        END,
        cr.CertificateRequestId DESC;
END;
GO

-- 6. Approve or Reject pending request (Admin / Super Admin)
CREATE OR ALTER PROCEDURE dbo.sp_Certificate_Review
    @CertificateRequestId bigint,
    @Approve bit,
    @Remarks nvarchar(500) = NULL,
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRAN;

        DECLARE @CurrentStatus nvarchar(30), @BranchId bigint;
        SELECT TOP 1 @CurrentStatus = Status, @BranchId = BranchId
        FROM dbo.CertificateRequests
        WHERE CertificateRequestId = @CertificateRequestId AND IsDeleted = 0;

        IF @CurrentStatus IS NULL
            THROW 50032, 'Certificate request not found.', 1;
        IF @CurrentStatus <> N'Pending'
            THROW 50033, 'Only pending certificate requests can be approved or rejected.', 1;

        DECLARE @NextStatus nvarchar(30) = CASE WHEN @Approve = 1 THEN N'Approved' ELSE N'Rejected' END;

        UPDATE dbo.CertificateRequests
        SET Status = @NextStatus,
            ApprovedByUserId = @ActorUserId,
            ApprovedAt = SYSUTCDATETIME(),
            Remarks = COALESCE(NULLIF(LTRIM(RTRIM(@Remarks)), N''), Remarks)
        WHERE CertificateRequestId = @CertificateRequestId;

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, BranchId, AfterJson)
        VALUES(@ActorUserId, @NextStatus, N'CertificateRequest', CONVERT(nvarchar(100), @CertificateRequestId), @BranchId,
               (SELECT @CertificateRequestId AS CertificateRequestId, @NextStatus AS Status FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));

        COMMIT TRAN;
        SELECT @NextStatus AS Status;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

-- 7. Get generation data (for auto-generating PDF only after Approved)
CREATE OR ALTER PROCEDURE dbo.sp_Certificate_GetGenerationData
    @CertificateRequestId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1
        cr.CertificateRequestId,
        cr.Status,
        cr.CertificateNumber,
        cr.BranchId,
        s.StudentId,
        s.Title,
        s.FullName AS StudentName,
        s.FatherName,
        s.AdmissionNumber,
        s.RegistrationNumber,
        s.AdmissionDate,
        c.CourseName,
        c.CourseCode,
        c.DurationMonths,
        b.BranchName,
        b.BranchCode,
        b.Address AS BranchAddress
    FROM dbo.CertificateRequests cr
    JOIN dbo.Students s ON s.StudentId = cr.StudentId AND s.IsDeleted = 0
    JOIN dbo.Branches b ON b.BranchId = cr.BranchId AND b.IsDeleted = 0
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    WHERE cr.CertificateRequestId = @CertificateRequestId AND cr.IsDeleted = 0;
END;
GO

-- 8. Issue certificate (Upload or Auto-Generate; strictly requires Approved/Issued)
CREATE OR ALTER PROCEDURE dbo.sp_Certificate_Issue
    @CertificateRequestId bigint,
    @CertificateSource nvarchar(20),
    @CertificateFileName nvarchar(255),
    @CertificateContentType nvarchar(100),
    @CertificateData varbinary(max),
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRAN;

        DECLARE @CurrentStatus nvarchar(30), @ExistingNumber nvarchar(60), @BranchId bigint;
        SELECT TOP 1 @CurrentStatus = Status, @ExistingNumber = CertificateNumber, @BranchId = BranchId
        FROM dbo.CertificateRequests
        WHERE CertificateRequestId = @CertificateRequestId AND IsDeleted = 0;

        IF @CurrentStatus IS NULL
            THROW 50032, 'Certificate request not found.', 1;
        IF @CurrentStatus NOT IN (N'Approved', N'Issued')
            THROW 50034, 'Admin must approve the certificate request before uploading or generating a certificate.', 1;

        DECLARE @CertNumber nvarchar(60) = @ExistingNumber;
        IF @CertNumber IS NULL
        BEGIN
            SET @CertNumber = N'CERT-' + CONVERT(nvarchar(4), YEAR(SYSDATETIME())) + N'-' +
                RIGHT(N'000000' + CONVERT(nvarchar(20), NEXT VALUE FOR dbo.CertificateNumberSequence), 6);
        END;

        UPDATE dbo.CertificateRequests
        SET Status = N'Issued',
            CertificateNumber = @CertNumber,
            CertificateSource = @CertificateSource,
            CertificateFileName = @CertificateFileName,
            CertificateContentType = @CertificateContentType,
            CertificateData = @CertificateData,
            IssuedByUserId = @ActorUserId,
            IssuedAt = SYSUTCDATETIME()
        WHERE CertificateRequestId = @CertificateRequestId;

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, BranchId, AfterJson)
        VALUES(@ActorUserId, N'Issue', N'CertificateRequest', CONVERT(nvarchar(100), @CertificateRequestId), @BranchId,
               (SELECT @CertificateRequestId AS CertificateRequestId, @CertNumber AS CertificateNumber,
                       @CertificateSource AS CertificateSource, @CertificateFileName AS CertificateFileName
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));

        COMMIT TRAN;
        SELECT @CertificateRequestId AS CertificateRequestId, @CertNumber AS CertificateNumber, @CertificateFileName AS CertificateFileName;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

-- 9. Fetch issued certificate file for download
CREATE OR ALTER PROCEDURE dbo.sp_Certificate_GetFile
    @CertificateRequestId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1
        cr.CertificateRequestId,
        cr.BranchId,
        cr.Status,
        cr.CertificateNumber,
        cr.CertificateSource,
        cr.CertificateFileName,
        cr.CertificateContentType,
        cr.CertificateData
    FROM dbo.CertificateRequests cr
    WHERE cr.CertificateRequestId = @CertificateRequestId
      AND cr.IsDeleted = 0;
END;
GO
GO

-- ============================================================================
-- SOURCE: 21_RefreshTokens.sql
-- ============================================================================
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
GO

-- ============================================================================
-- SOURCE: 22_PublicPortalAndCertificateVerify.sql
-- ============================================================================
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Public_GetHomeData
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP 12
        CourseId,
        CourseName,
        CourseCode,
        DurationMonths,
        DefaultFee
    FROM dbo.Courses
    WHERE IsActive = 1 AND IsDeleted = 0
    ORDER BY CourseId;

    SELECT
        (SELECT COUNT_BIG(*) FROM dbo.Courses WHERE IsActive = 1 AND IsDeleted = 0) AS ActiveCourses,
        (SELECT COUNT_BIG(*) FROM dbo.Branches WHERE IsActive = 1 AND IsDeleted = 0) AS ActiveBranches,
        (SELECT COUNT_BIG(*) FROM dbo.Students WHERE IsDeleted = 0) AS RegisteredStudents,
        (SELECT COUNT_BIG(*) FROM dbo.CertificateRequests WHERE IsDeleted = 0 AND Status = N'Issued') AS IssuedCertificates;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Public_VerifyCertificate
    @Code nvarchar(60)
AS
BEGIN
    SET NOCOUNT ON;
    SET @Code = NULLIF(LTRIM(RTRIM(@Code)), N'');
    IF @Code IS NULL RETURN;

    SELECT TOP 1
        s.FullName AS StudentName,
        s.AdmissionNumber,
        s.RegistrationNumber,
        c.CourseName,
        c.CourseCode,
        b.BranchName,
        b.BranchCode,
        cr.Status AS CertificateStatus,
        cr.CertificateNumber,
        cr.IssuedAt
    FROM dbo.Students s
    JOIN dbo.Branches b ON b.BranchId = s.BranchId AND b.IsDeleted = 0
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    LEFT JOIN dbo.CertificateRequests cr ON cr.StudentId = s.StudentId AND cr.IsDeleted = 0
    WHERE s.IsDeleted = 0
      AND (
          cr.CertificateNumber = @Code
          OR s.AdmissionNumber = @Code
          OR s.RegistrationNumber = @Code
      )
    ORDER BY cr.CertificateRequestId DESC;
END;
GO
GO

-- ============================================================================
-- SOURCE: 23_SiteAnnouncementAndTicker.sql
-- ============================================================================
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.SiteAnnouncements', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.SiteAnnouncements
    (
        AnnouncementId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        OffersText nvarchar(500) NOT NULL,
        NotificationsText nvarchar(500) NOT NULL,
        DefaultMode nvarchar(20) NOT NULL CONSTRAINT DF_SiteAnnouncements_DefaultMode DEFAULT N'Offers',
        IsEnabled bit NOT NULL CONSTRAINT DF_SiteAnnouncements_IsEnabled DEFAULT 1,
        UpdatedBy bigint NULL CONSTRAINT FK_SiteAnnouncements_UpdatedBy REFERENCES dbo.Users(UserId),
        UpdatedAt datetime2 NOT NULL CONSTRAINT DF_SiteAnnouncements_UpdatedAt DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.SiteAnnouncements)
BEGIN
    INSERT dbo.SiteAnnouncements(OffersText, NotificationsText, DefaultMode, IsEnabled)
    VALUES(
        N'Early-Bird Scholarship & Special Fee Discounts on ADCA, DCA & PGDCA Admissions — Enroll Today!',
        N'ADCA, DCA & NIELIT O Level New Batches Starting Soon • Online Certificate Verification Live!',
        N'Offers',
        1
    );
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_SiteAnnouncement_Get
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1
        AnnouncementId,
        OffersText,
        NotificationsText,
        DefaultMode,
        IsEnabled,
        UpdatedAt
    FROM dbo.SiteAnnouncements
    ORDER BY AnnouncementId DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_SiteAnnouncement_Upsert
    @OffersText nvarchar(500),
    @NotificationsText nvarchar(500),
    @DefaultMode nvarchar(20) = N'Offers',
    @IsEnabled bit = 1,
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @OffersText = COALESCE(NULLIF(LTRIM(RTRIM(@OffersText)), N''), N'No active offers at the moment.');
    SET @NotificationsText = COALESCE(NULLIF(LTRIM(RTRIM(@NotificationsText)), N''), N'No new notifications at the moment.');
    SET @DefaultMode = CASE WHEN @DefaultMode = N'Notifications' THEN N'Notifications' ELSE N'Offers' END;

    BEGIN TRY
        BEGIN TRAN;

        DECLARE @Id bigint = (SELECT TOP 1 AnnouncementId FROM dbo.SiteAnnouncements ORDER BY AnnouncementId DESC);
        IF @Id IS NULL
        BEGIN
            INSERT dbo.SiteAnnouncements(OffersText, NotificationsText, DefaultMode, IsEnabled, UpdatedBy)
            VALUES(@OffersText, @NotificationsText, @DefaultMode, @IsEnabled, @ActorUserId);
            SET @Id = SCOPE_IDENTITY();
        END
        ELSE
        BEGIN
            UPDATE dbo.SiteAnnouncements
            SET OffersText = @OffersText,
                NotificationsText = @NotificationsText,
                DefaultMode = @DefaultMode,
                IsEnabled = @IsEnabled,
                UpdatedBy = @ActorUserId,
                UpdatedAt = SYSUTCDATETIME()
            WHERE AnnouncementId = @Id;
        END;

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, AfterJson)
        VALUES(@ActorUserId, N'Update', N'SiteAnnouncement', CONVERT(nvarchar(100), @Id),
               (SELECT @Id AS AnnouncementId, @OffersText AS OffersText, @NotificationsText AS NotificationsText,
                       @DefaultMode AS DefaultMode, @IsEnabled AS IsEnabled FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));

        COMMIT TRAN;

        SELECT @Id AS AnnouncementId, @OffersText AS OffersText, @NotificationsText AS NotificationsText,
               @DefaultMode AS DefaultMode, @IsEnabled AS IsEnabled, SYSUTCDATETIME() AS UpdatedAt;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Public_GetHomeData
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP 12
        CourseId,
        CourseName,
        CourseCode,
        DurationMonths,
        DefaultFee
    FROM dbo.Courses
    WHERE IsActive = 1 AND IsDeleted = 0
    ORDER BY CourseId;

    SELECT
        (SELECT COUNT_BIG(*) FROM dbo.Courses WHERE IsActive = 1 AND IsDeleted = 0) AS ActiveCourses,
        (SELECT COUNT_BIG(*) FROM dbo.Branches WHERE IsActive = 1 AND IsDeleted = 0) AS ActiveBranches,
        (SELECT COUNT_BIG(*) FROM dbo.Students WHERE IsDeleted = 0) AS RegisteredStudents,
        (SELECT COUNT_BIG(*) FROM dbo.CertificateRequests WHERE IsDeleted = 0 AND Status = N'Issued') AS IssuedCertificates;

    SELECT TOP 1
        AnnouncementId,
        OffersText,
        NotificationsText,
        DefaultMode,
        IsEnabled,
        UpdatedAt
    FROM dbo.SiteAnnouncements
    ORDER BY AnnouncementId DESC;
END;
GO
GO

-- ============================================================================
-- SOURCE: 24_CertificateVerificationKey.sql
-- ============================================================================
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- 1. Add VerificationKey column to dbo.CertificateRequests
IF COL_LENGTH('dbo.CertificateRequests', 'VerificationKey') IS NULL
    ALTER TABLE dbo.CertificateRequests ADD VerificationKey nvarchar(32) NULL;
GO

-- 2. Backfill existing records with a unique key if already Issued or Approved
UPDATE dbo.CertificateRequests
SET VerificationKey = UPPER(N'KEY-' + SUBSTRING(REPLACE(CONVERT(nvarchar(36), NEWID()), N'-', N''), 1, 12))
WHERE VerificationKey IS NULL
  AND IsDeleted = 0
  AND Status IN (N'Approved', N'Issued');
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'UX_CertificateRequests_VerificationKey'
      AND object_id = OBJECT_ID('dbo.CertificateRequests')
)
BEGIN
    CREATE UNIQUE INDEX UX_CertificateRequests_VerificationKey
        ON dbo.CertificateRequests(VerificationKey)
        WHERE VerificationKey IS NOT NULL AND IsDeleted = 0;
END;
GO

-- 3. Update sp_Student_GetPaged to include VerificationKey
CREATE OR ALTER PROCEDURE dbo.sp_Student_GetPaged
    @UserId bigint,
    @BranchId bigint = NULL,
    @Search nvarchar(150) = NULL,
    @Page int = 1,
    @PageSize int = 10
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsGlobalViewer bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0
          AND r.RoleName IN (N'Super Admin', N'Admin')
          AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    IF @Page < 1 SET @Page = 1;
    IF @PageSize < 1 OR @PageSize > 100 SET @PageSize = 10;
    SET @Search = NULLIF(LTRIM(RTRIM(@Search)), N'');

    SELECT COUNT_BIG(*) AS TotalCount
    FROM dbo.Students s
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    WHERE s.IsDeleted = 0
      AND (@IsGlobalViewer = 1 OR s.BranchId = @BranchId)
      AND (
          @Search IS NULL
          OR s.RegistrationNumber LIKE N'%' + @Search + N'%'
          OR s.AdmissionNumber LIKE N'%' + @Search + N'%'
          OR s.FullName LIKE N'%' + @Search + N'%'
          OR s.Phone LIKE N'%' + @Search + N'%'
          OR s.Email LIKE N'%' + @Search + N'%'
          OR c.CourseName LIKE N'%' + @Search + N'%'
      );

    SELECT
        s.StudentId,
        s.AdmissionNumber,
        s.RegistrationNumber,
        s.FullName,
        s.Email,
        s.Phone,
        s.DateOfBirth,
        s.AdmissionDate,
        s.CourseFee,
        c.CourseName,
        c.CourseCode,
        s.IsActive,
        b.BranchName,
        s.CreatedAt,
        cr.CertificateRequestId,
        cr.Status AS CertificateStatus,
        cr.CertificateNumber,
        cr.VerificationKey,
        cr.CertificateSource,
        cr.CertificateFileName
    FROM dbo.Students s
    JOIN dbo.Branches b ON b.BranchId = s.BranchId
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    OUTER APPLY (
        SELECT TOP 1
            r.CertificateRequestId,
            r.Status,
            r.CertificateNumber,
            r.VerificationKey,
            r.CertificateSource,
            r.CertificateFileName
        FROM dbo.CertificateRequests r
        WHERE r.StudentId = s.StudentId AND r.IsDeleted = 0
        ORDER BY r.CertificateRequestId DESC
    ) cr
    WHERE s.IsDeleted = 0
      AND (@IsGlobalViewer = 1 OR s.BranchId = @BranchId)
      AND (
          @Search IS NULL
          OR s.RegistrationNumber LIKE N'%' + @Search + N'%'
          OR s.AdmissionNumber LIKE N'%' + @Search + N'%'
          OR s.FullName LIKE N'%' + @Search + N'%'
          OR s.Phone LIKE N'%' + @Search + N'%'
          OR s.Email LIKE N'%' + @Search + N'%'
          OR c.CourseName LIKE N'%' + @Search + N'%'
      )
    ORDER BY s.CreatedAt DESC, s.StudentId DESC
    OFFSET (@Page - 1) * @PageSize ROWS FETCH NEXT @PageSize ROWS ONLY;
END;
GO

-- 4. Update sp_Certificate_GetRequests to include VerificationKey
CREATE OR ALTER PROCEDURE dbo.sp_Certificate_GetRequests
    @ActorUserId bigint,
    @ActorBranchId bigint = NULL,
    @IsGlobalActor bit = 0,
    @Status nvarchar(30) = NULL,
    @Search nvarchar(150) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @Status = NULLIF(LTRIM(RTRIM(@Status)), N'');
    SET @Search = NULLIF(LTRIM(RTRIM(@Search)), N'');

    SELECT
        cr.CertificateRequestId,
        cr.StudentId,
        cr.BranchId,
        s.AdmissionNumber,
        s.RegistrationNumber,
        s.FullName AS StudentName,
        s.Phone,
        c.CourseName,
        c.CourseCode,
        b.BranchName,
        b.BranchCode,
        cr.Status,
        cr.CertificateNumber,
        cr.VerificationKey,
        cr.Remarks,
        cr.RequestedAt,
        req.FullName AS RequestedByName,
        cr.ApprovedAt,
        app.FullName AS ApprovedByName,
        cr.CertificateSource,
        cr.CertificateFileName,
        cr.IssuedAt,
        iss.FullName AS IssuedByName,
        CAST(CASE WHEN cr.CertificateData IS NOT NULL THEN 1 ELSE 0 END AS bit) AS HasCertificateFile
    FROM dbo.CertificateRequests cr
    JOIN dbo.Students s ON s.StudentId = cr.StudentId AND s.IsDeleted = 0
    JOIN dbo.Branches b ON b.BranchId = cr.BranchId AND b.IsDeleted = 0
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    JOIN dbo.Users req ON req.UserId = cr.RequestedByUserId
    LEFT JOIN dbo.Users app ON app.UserId = cr.ApprovedByUserId
    LEFT JOIN dbo.Users iss ON iss.UserId = cr.IssuedByUserId
    WHERE cr.IsDeleted = 0
      AND (@IsGlobalActor = 1 OR cr.BranchId = @ActorBranchId)
      AND (@Status IS NULL OR cr.Status = @Status)
      AND (
          @Search IS NULL
          OR s.FullName LIKE N'%' + @Search + N'%'
          OR s.AdmissionNumber LIKE N'%' + @Search + N'%'
          OR s.RegistrationNumber LIKE N'%' + @Search + N'%'
          OR cr.CertificateNumber LIKE N'%' + @Search + N'%'
          OR cr.VerificationKey LIKE N'%' + @Search + N'%'
          OR b.BranchName LIKE N'%' + @Search + N'%'
      )
    ORDER BY
        CASE cr.Status
            WHEN N'Pending' THEN 1
            WHEN N'Approved' THEN 2
            WHEN N'Issued' THEN 3
            ELSE 4
        END,
        cr.CertificateRequestId DESC;
END;
GO

-- 5. Update sp_Certificate_GetGenerationData to include VerificationKey
CREATE OR ALTER PROCEDURE dbo.sp_Certificate_GetGenerationData
    @CertificateRequestId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1
        cr.CertificateRequestId,
        cr.Status,
        cr.CertificateNumber,
        cr.VerificationKey,
        cr.BranchId,
        s.StudentId,
        s.Title,
        s.FullName AS StudentName,
        s.FatherName,
        s.AdmissionNumber,
        s.RegistrationNumber,
        s.AdmissionDate,
        c.CourseName,
        c.CourseCode,
        c.DurationMonths,
        b.BranchName,
        b.BranchCode,
        b.Address AS BranchAddress
    FROM dbo.CertificateRequests cr
    JOIN dbo.Students s ON s.StudentId = cr.StudentId AND s.IsDeleted = 0
    JOIN dbo.Branches b ON b.BranchId = cr.BranchId AND b.IsDeleted = 0
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    WHERE cr.CertificateRequestId = @CertificateRequestId AND cr.IsDeleted = 0;
END;
GO

-- 6. Update sp_Certificate_Review to pre-assign unique VerificationKey on Approval
CREATE OR ALTER PROCEDURE dbo.sp_Certificate_Review
    @CertificateRequestId bigint,
    @Approve bit,
    @Remarks nvarchar(500) = NULL,
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRAN;

        DECLARE @CurrentStatus nvarchar(30), @BranchId bigint, @ExistingKey nvarchar(32);
        SELECT TOP 1 @CurrentStatus = Status, @BranchId = BranchId, @ExistingKey = VerificationKey
        FROM dbo.CertificateRequests
        WHERE CertificateRequestId = @CertificateRequestId AND IsDeleted = 0;

        IF @CurrentStatus IS NULL
            THROW 50032, 'Certificate request not found.', 1;
        IF @CurrentStatus <> N'Pending'
            THROW 50033, 'Only pending certificate requests can be approved or rejected.', 1;

        DECLARE @NextStatus nvarchar(30) = CASE WHEN @Approve = 1 THEN N'Approved' ELSE N'Rejected' END;
        DECLARE @VerKey nvarchar(32) = CASE
            WHEN @Approve = 1 THEN COALESCE(@ExistingKey, UPPER(N'KEY-' + SUBSTRING(REPLACE(CONVERT(nvarchar(36), NEWID()), N'-', N''), 1, 12)))
            ELSE @ExistingKey
        END;

        UPDATE dbo.CertificateRequests
        SET Status = @NextStatus,
            VerificationKey = @VerKey,
            ApprovedByUserId = @ActorUserId,
            ApprovedAt = SYSUTCDATETIME(),
            Remarks = COALESCE(NULLIF(LTRIM(RTRIM(@Remarks)), N''), Remarks)
        WHERE CertificateRequestId = @CertificateRequestId;

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, BranchId, AfterJson)
        VALUES(@ActorUserId, @NextStatus, N'CertificateRequest', CONVERT(nvarchar(100), @CertificateRequestId), @BranchId,
               (SELECT @CertificateRequestId AS CertificateRequestId, @NextStatus AS Status, @VerKey AS VerificationKey FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));

        COMMIT TRAN;
        SELECT @NextStatus AS Status;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

-- 7. Update sp_Certificate_Issue to persist and return VerificationKey
CREATE OR ALTER PROCEDURE dbo.sp_Certificate_Issue
    @CertificateRequestId bigint,
    @CertificateSource nvarchar(20),
    @CertificateFileName nvarchar(255),
    @CertificateContentType nvarchar(100),
    @CertificateData varbinary(max),
    @VerificationKey nvarchar(32) = NULL,
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRAN;

        DECLARE @CurrentStatus nvarchar(30), @ExistingNumber nvarchar(60), @ExistingKey nvarchar(32), @BranchId bigint;
        SELECT TOP 1
            @CurrentStatus = Status,
            @ExistingNumber = CertificateNumber,
            @ExistingKey = VerificationKey,
            @BranchId = BranchId
        FROM dbo.CertificateRequests
        WHERE CertificateRequestId = @CertificateRequestId AND IsDeleted = 0;

        IF @CurrentStatus IS NULL
            THROW 50032, 'Certificate request not found.', 1;
        IF @CurrentStatus NOT IN (N'Approved', N'Issued')
            THROW 50034, 'Admin must approve the certificate request before uploading or generating a certificate.', 1;

        DECLARE @CertNumber nvarchar(60) = @ExistingNumber;
        IF @CertNumber IS NULL
        BEGIN
            SET @CertNumber = N'CERT-' + CONVERT(nvarchar(4), YEAR(SYSDATETIME())) + N'-' +
                RIGHT(N'000000' + CONVERT(nvarchar(20), NEXT VALUE FOR dbo.CertificateNumberSequence), 6);
        END;

        DECLARE @FinalKey nvarchar(32) = COALESCE(
            NULLIF(LTRIM(RTRIM(@VerificationKey)), N''),
            @ExistingKey,
            UPPER(N'KEY-' + SUBSTRING(REPLACE(CONVERT(nvarchar(36), NEWID()), N'-', N''), 1, 12))
        );

        UPDATE dbo.CertificateRequests
        SET Status = N'Issued',
            CertificateNumber = @CertNumber,
            VerificationKey = @FinalKey,
            CertificateSource = @CertificateSource,
            CertificateFileName = @CertificateFileName,
            CertificateContentType = @CertificateContentType,
            CertificateData = @CertificateData,
            IssuedByUserId = @ActorUserId,
            IssuedAt = SYSUTCDATETIME()
        WHERE CertificateRequestId = @CertificateRequestId;

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, BranchId, AfterJson)
        VALUES(@ActorUserId, N'Issue', N'CertificateRequest', CONVERT(nvarchar(100), @CertificateRequestId), @BranchId,
               (SELECT @CertificateRequestId AS CertificateRequestId, @CertNumber AS CertificateNumber,
                       @FinalKey AS VerificationKey, @CertificateSource AS CertificateSource,
                       @CertificateFileName AS CertificateFileName
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));

        COMMIT TRAN;
        SELECT @CertificateRequestId AS CertificateRequestId,
               @CertNumber AS CertificateNumber,
               @FinalKey AS VerificationKey,
               @CertificateFileName AS CertificateFileName;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

-- 8. Update sp_Public_VerifyCertificate to verify by VerificationKey (and fallback IDs) and return VerificationKey
CREATE OR ALTER PROCEDURE dbo.sp_Public_VerifyCertificate
    @Code nvarchar(60)
AS
BEGIN
    SET NOCOUNT ON;
    SET @Code = NULLIF(LTRIM(RTRIM(@Code)), N'');
    IF @Code IS NULL RETURN;

    SELECT TOP 1
        s.FullName AS StudentName,
        s.AdmissionNumber,
        s.RegistrationNumber,
        c.CourseName,
        c.CourseCode,
        b.BranchName,
        b.BranchCode,
        cr.Status AS CertificateStatus,
        cr.CertificateNumber,
        cr.VerificationKey,
        cr.IssuedAt
    FROM dbo.Students s
    JOIN dbo.Branches b ON b.BranchId = s.BranchId AND b.IsDeleted = 0
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    LEFT JOIN dbo.CertificateRequests cr ON cr.StudentId = s.StudentId AND cr.IsDeleted = 0
    WHERE s.IsDeleted = 0
      AND (
          cr.VerificationKey = @Code
          OR cr.CertificateNumber = @Code
          OR s.AdmissionNumber = @Code
          OR s.RegistrationNumber = @Code
      )
    ORDER BY cr.CertificateRequestId DESC;
END;
GO
GO

-- ============================================================================
-- SOURCE: 25_AdmissionAndMonthlyAmount.sql
-- ============================================================================
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- 1. Add AdmissionAmount and MonthlyAmount columns to dbo.Students
IF COL_LENGTH('dbo.Students', 'AdmissionAmount') IS NULL
BEGIN
    ALTER TABLE dbo.Students
        ADD AdmissionAmount decimal(18,2) NOT NULL
            CONSTRAINT DF_Students_AdmissionAmount DEFAULT (0);
END;
GO

IF COL_LENGTH('dbo.Students', 'MonthlyAmount') IS NULL
BEGIN
    ALTER TABLE dbo.Students
        ADD MonthlyAmount decimal(18,2) NOT NULL
            CONSTRAINT DF_Students_MonthlyAmount DEFAULT (0);
END;
GO

-- Backfill MonthlyAmount for existing registrations based on CourseFee, AdmissionAmount, and DurationMonths
UPDATE s
SET s.MonthlyAmount = CASE
    WHEN ISNULL(c.DurationMonths, 0) > 0 AND ISNULL(s.CourseFee, 0) >= ISNULL(s.AdmissionAmount, 0)
        THEN ROUND((ISNULL(s.CourseFee, 0) - ISNULL(s.AdmissionAmount, 0)) / CONVERT(decimal(18,4), c.DurationMonths), 2)
    ELSE 0
END
FROM dbo.Students s
LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
WHERE ISNULL(s.MonthlyAmount, 0) = 0 AND ISNULL(c.DurationMonths, 0) > 0;
GO

-- 2. Update sp_Student_Register to store AdmissionAmount and computed MonthlyAmount
CREATE OR ALTER PROCEDURE dbo.sp_Student_Register
    @BranchId bigint,
    @CreatedBy bigint,
    @CourseId bigint,
    @BatchId bigint = NULL,
    @RegistrationNumber nvarchar(50) = NULL,
    @Title nvarchar(10),
    @ApplicantName nvarchar(150),
    @Relationship nvarchar(40),
    @FatherName nvarchar(150),
    @MotherName nvarchar(150),
    @Gender nvarchar(20),
    @DateOfBirth date,
    @RegisteredUnder nvarchar(150),
    @PasswordHash nvarchar(500) = NULL,
    @CourseFee decimal(18,2),
    @AdmissionAmount decimal(18,2) = 0,
    @AdmissionDate date,
    @Email nvarchar(255),
    @Mobile nvarchar(30),
    @GuardianPhone nvarchar(30),
    @ProtectedAadhaar nvarchar(max),
    @LearningMode nvarchar(30),
    @HigherEducation nvarchar(100),
    @Category nvarchar(50),
    @QualificationDocumentData varbinary(max) = NULL,
    @QualificationDocumentContentType nvarchar(100) = NULL,
    @PhotoData varbinary(max) = NULL,
    @PhotoContentType nvarchar(100) = NULL,
    @SignatureData varbinary(max) = NULL,
    @SignatureContentType nvarchar(100) = NULL,
    @Address nvarchar(500),
    @Country nvarchar(100) = N'India',
    @State nvarchar(100),
    @District nvarchar(100),
    @PinCode nvarchar(10),
    @SheetNo nvarchar(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;

        SET @RegistrationNumber = NULLIF(LTRIM(RTRIM(@RegistrationNumber)), N'');
        IF @RegistrationNumber IS NOT NULL
           AND EXISTS (SELECT 1 FROM dbo.Students WHERE RegistrationNumber = @RegistrationNumber AND IsDeleted = 0)
            THROW 50013, 'This registration number (Redg No.) already exists.', 1;

        IF @AdmissionAmount < 0
            THROW 50014, 'Admission amount cannot be negative.', 1;
        IF @AdmissionAmount > @CourseFee
            THROW 50015, 'Admission amount cannot exceed total course fee.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Branches WHERE BranchId = @BranchId AND IsActive = 1 AND IsDeleted = 0)
            THROW 50009, 'Selected branch is unavailable.', 1;

        DECLARE @DurationMonths int = NULL;
        SELECT TOP 1 @DurationMonths = DurationMonths
        FROM dbo.Courses
        WHERE CourseId = @CourseId AND IsActive = 1 AND IsDeleted = 0
          AND (BranchId = @BranchId OR BranchId IS NULL);

        IF NOT EXISTS (SELECT 1 FROM dbo.Courses WHERE CourseId = @CourseId AND IsActive = 1 AND IsDeleted = 0
                       AND (BranchId = @BranchId OR BranchId IS NULL))
            THROW 50010, 'Selected course is unavailable for this branch.', 1;

        IF @BatchId IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.Batches WHERE BatchId = @BatchId AND CourseId = @CourseId AND IsActive = 1 AND IsDeleted = 0
              AND (BranchId = @BranchId OR BranchId IS NULL)
        )
            THROW 50011, 'Selected batch is unavailable for this course and branch.', 1;

        DECLARE @MonthlyAmount decimal(18,2) = CASE
            WHEN ISNULL(@DurationMonths, 0) > 0
                THEN ROUND((@CourseFee - @AdmissionAmount) / CONVERT(decimal(18,4), @DurationMonths), 2)
            ELSE 0
        END;

        DECLARE @AdmissionNumber nvarchar(50) =
            N'GA-' + CONVERT(nvarchar(4), YEAR(SYSDATETIME())) + N'-' +
            RIGHT(N'000000' + CONVERT(nvarchar(20), NEXT VALUE FOR dbo.StudentRegistrationSequence), 6);

        INSERT dbo.Students(
            BranchId, AdmissionNumber, RegistrationNumber, FullName, Email, Phone, DateOfBirth, IsActive,
            CreatedBy, Title, Relationship, FatherName, MotherName, Gender, GuardianPhone,
            ProtectedAadhaar, LearningMode, HigherEducation, Category, Address, Country, State, District,
            PinCode, SheetNo, RegisteredUnder, PasswordHash, CourseId, BatchId, CourseFee, AdmissionAmount, MonthlyAmount,
            AdmissionDate, QualificationDocumentData, QualificationDocumentContentType,
            PhotoData, PhotoContentType, SignatureData, SignatureContentType
        )
        VALUES(
            @BranchId, @AdmissionNumber, @RegistrationNumber, @ApplicantName, @Email, @Mobile, @DateOfBirth, 1,
            @CreatedBy, @Title, @Relationship, @FatherName, @MotherName, @Gender, @GuardianPhone,
            @ProtectedAadhaar, @LearningMode, @HigherEducation, @Category, @Address, COALESCE(NULLIF(LTRIM(RTRIM(@Country)), N''), N'India'),
            @State, @District, @PinCode, @SheetNo, @RegisteredUnder, @PasswordHash, @CourseId, @BatchId, @CourseFee, @AdmissionAmount, @MonthlyAmount,
            @AdmissionDate, @QualificationDocumentData, @QualificationDocumentContentType,
            @PhotoData, @PhotoContentType, @SignatureData, @SignatureContentType
        );
        DECLARE @StudentId bigint = SCOPE_IDENTITY();

        INSERT dbo.Admissions(BranchId, StudentId, CourseId, ApplicantName, Email, Phone, Status, CreatedBy, RegistrationFee)
        VALUES(@BranchId, @StudentId, @CourseId, @ApplicantName, @Email, @Mobile, N'Admitted', @CreatedBy, @CourseFee);

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, BranchId, AfterJson)
        VALUES(@CreatedBy, N'Register', N'Student', CONVERT(nvarchar(100), @StudentId), @BranchId,
               (SELECT @StudentId AS StudentId, @AdmissionNumber AS AdmissionNumber, @RegistrationNumber AS RegistrationNumber, @CourseId AS CourseId, @CourseFee AS CourseFee, @AdmissionAmount AS AdmissionAmount, @MonthlyAmount AS MonthlyAmount FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));

        COMMIT TRAN;
        SELECT @StudentId AS StudentId, @AdmissionNumber AS AdmissionNumber, @RegistrationNumber AS RegistrationNumber, @AdmissionAmount AS AdmissionAmount, @MonthlyAmount AS MonthlyAmount;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

-- 3. Update sp_Student_GetPaged to return AdmissionAmount, MonthlyAmount & DurationMonths
CREATE OR ALTER PROCEDURE dbo.sp_Student_GetPaged
    @UserId bigint,
    @BranchId bigint = NULL,
    @Search nvarchar(150) = NULL,
    @Page int = 1,
    @PageSize int = 10
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsGlobalViewer bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0
          AND r.RoleName IN (N'Super Admin', N'Admin')
          AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    IF @Page < 1 SET @Page = 1;
    IF @PageSize < 1 OR @PageSize > 100 SET @PageSize = 10;
    SET @Search = NULLIF(LTRIM(RTRIM(@Search)), N'');

    SELECT COUNT_BIG(*) AS TotalCount
    FROM dbo.Students s
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    WHERE s.IsDeleted = 0
      AND (@IsGlobalViewer = 1 OR s.BranchId = @BranchId)
      AND (
          @Search IS NULL
          OR s.RegistrationNumber LIKE N'%' + @Search + N'%'
          OR s.AdmissionNumber LIKE N'%' + @Search + N'%'
          OR s.FullName LIKE N'%' + @Search + N'%'
          OR s.Phone LIKE N'%' + @Search + N'%'
          OR s.Email LIKE N'%' + @Search + N'%'
          OR c.CourseName LIKE N'%' + @Search + N'%'
      );

    SELECT
        s.StudentId,
        s.AdmissionNumber,
        s.RegistrationNumber,
        s.FullName,
        s.Email,
        s.Phone,
        s.DateOfBirth,
        s.AdmissionDate,
        s.CourseFee,
        s.AdmissionAmount,
        CASE
            WHEN ISNULL(s.MonthlyAmount, 0) = 0 AND ISNULL(c.DurationMonths, 0) > 0 AND ISNULL(s.CourseFee, 0) >= ISNULL(s.AdmissionAmount, 0)
                THEN ROUND((ISNULL(s.CourseFee, 0) - ISNULL(s.AdmissionAmount, 0)) / CONVERT(decimal(18,4), c.DurationMonths), 2)
            ELSE s.MonthlyAmount
        END AS MonthlyAmount,
        c.DurationMonths,
        c.CourseName,
        c.CourseCode,
        s.IsActive,
        b.BranchName,
        s.CreatedAt,
        cr.CertificateRequestId,
        cr.Status AS CertificateStatus,
        cr.CertificateNumber,
        cr.VerificationKey,
        cr.CertificateSource,
        cr.CertificateFileName
    FROM dbo.Students s
    JOIN dbo.Branches b ON b.BranchId = s.BranchId
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    OUTER APPLY (
        SELECT TOP 1
            r.CertificateRequestId,
            r.Status,
            r.CertificateNumber,
            r.VerificationKey,
            r.CertificateSource,
            r.CertificateFileName
        FROM dbo.CertificateRequests r
        WHERE r.StudentId = s.StudentId AND r.IsDeleted = 0
        ORDER BY r.CertificateRequestId DESC
    ) cr
    WHERE s.IsDeleted = 0
      AND (@IsGlobalViewer = 1 OR s.BranchId = @BranchId)
      AND (
          @Search IS NULL
          OR s.RegistrationNumber LIKE N'%' + @Search + N'%'
          OR s.AdmissionNumber LIKE N'%' + @Search + N'%'
          OR s.FullName LIKE N'%' + @Search + N'%'
          OR s.Phone LIKE N'%' + @Search + N'%'
          OR s.Email LIKE N'%' + @Search + N'%'
          OR c.CourseName LIKE N'%' + @Search + N'%'
      )
    ORDER BY s.CreatedAt DESC, s.StudentId DESC
    OFFSET (@Page - 1) * @PageSize ROWS FETCH NEXT @PageSize ROWS ONLY;
END;
GO

-- 4. Update sp_Student_GetAllForExport to return AdmissionAmount, MonthlyAmount & DurationMonths
CREATE OR ALTER PROCEDURE dbo.sp_Student_GetAllForExport
    @UserId bigint,
    @BranchId bigint = NULL,
    @Search nvarchar(150) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsGlobalViewer bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0
          AND r.RoleName IN (N'Super Admin', N'Admin')
          AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    SET @Search = NULLIF(LTRIM(RTRIM(@Search)), N'');

    SELECT
        s.StudentId,
        s.RegistrationNumber,
        s.AdmissionNumber,
        s.Title,
        s.FullName,
        s.FatherName,
        s.MotherName,
        s.Gender,
        s.DateOfBirth,
        s.Email,
        s.Phone,
        s.GuardianPhone,
        c.CourseName,
        c.CourseCode,
        c.DurationMonths,
        bt.BatchName,
        s.CourseFee,
        s.AdmissionAmount,
        CASE
            WHEN ISNULL(s.MonthlyAmount, 0) = 0 AND ISNULL(c.DurationMonths, 0) > 0 AND ISNULL(s.CourseFee, 0) >= ISNULL(s.AdmissionAmount, 0)
                THEN ROUND((ISNULL(s.CourseFee, 0) - ISNULL(s.AdmissionAmount, 0)) / CONVERT(decimal(18,4), c.DurationMonths), 2)
            ELSE s.MonthlyAmount
        END AS MonthlyAmount,
        s.AdmissionDate,
        s.LearningMode,
        s.Category,
        s.RegisteredUnder,
        s.SheetNo,
        s.Address,
        s.District,
        s.State,
        COALESCE(s.Country, N'India') AS Country,
        s.PinCode,
        b.BranchName,
        s.IsActive,
        s.CreatedAt
    FROM dbo.Students s
    JOIN dbo.Branches b ON b.BranchId = s.BranchId
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    LEFT JOIN dbo.Batches bt ON bt.BatchId = s.BatchId
    WHERE s.IsDeleted = 0
      AND (@IsGlobalViewer = 1 OR s.BranchId = @BranchId)
      AND (
          @Search IS NULL
          OR s.RegistrationNumber LIKE N'%' + @Search + N'%'
          OR s.AdmissionNumber LIKE N'%' + @Search + N'%'
          OR s.FullName LIKE N'%' + @Search + N'%'
          OR s.Phone LIKE N'%' + @Search + N'%'
          OR s.Email LIKE N'%' + @Search + N'%'
          OR c.CourseName LIKE N'%' + @Search + N'%'
      )
    ORDER BY s.CreatedAt DESC, s.StudentId DESC;
END;
GO

-- 5. Update sp_Student_GetAdmissionForm to return AdmissionAmount and MonthlyAmount
CREATE OR ALTER PROCEDURE dbo.sp_Student_GetAdmissionForm
    @StudentId bigint,
    @UserId bigint,
    @BranchId bigint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsGlobalViewer bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0
          AND r.RoleName IN (N'Super Admin', N'Admin')
          AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    SELECT TOP 1
        s.StudentId,
        s.AdmissionNumber,
        s.RegistrationNumber,
        s.Title,
        s.FullName,
        s.Relationship,
        s.FatherName,
        s.MotherName,
        s.Gender,
        s.DateOfBirth,
        s.Email,
        s.Phone,
        s.GuardianPhone,
        s.ProtectedAadhaar,
        s.LearningMode,
        s.HigherEducation,
        s.Category,
        s.Address,
        COALESCE(s.Country, N'India') AS Country,
        s.State,
        s.District,
        s.PinCode,
        s.SheetNo,
        s.RegisteredUnder,
        s.CourseFee,
        s.AdmissionAmount,
        CASE
            WHEN ISNULL(s.MonthlyAmount, 0) = 0 AND ISNULL(c.DurationMonths, 0) > 0 AND ISNULL(s.CourseFee, 0) >= ISNULL(s.AdmissionAmount, 0)
                THEN ROUND((ISNULL(s.CourseFee, 0) - ISNULL(s.AdmissionAmount, 0)) / CONVERT(decimal(18,4), c.DurationMonths), 2)
            ELSE s.MonthlyAmount
        END AS MonthlyAmount,
        s.AdmissionDate,
        s.CreatedAt,
        b.BranchName,
        b.BranchCode,
        b.Address AS BranchAddress,
        b.Phone AS BranchPhone,
        c.CourseName,
        c.CourseCode,
        c.DurationMonths,
        bt.BatchName,
        s.PhotoData,
        s.PhotoContentType,
        s.SignatureData,
        s.SignatureContentType
    FROM dbo.Students s
    JOIN dbo.Branches b ON b.BranchId = s.BranchId
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    LEFT JOIN dbo.Batches bt ON bt.BatchId = s.BatchId
    WHERE s.StudentId = @StudentId
      AND s.IsDeleted = 0
      AND (@IsGlobalViewer = 1 OR s.BranchId = @BranchId);
END;
GO
GO

-- ============================================================================
-- SOURCE: 26_AttendanceAndExams.sql
-- ============================================================================
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================================
-- 1. RBAC PAGES & PERMISSIONS FOR ATTENDANCE AND EXAMS
-- ============================================================================
DECLARE @AcademicModuleId bigint = (SELECT TOP 1 ModuleId FROM dbo.Modules WHERE ModuleName = N'Academic' AND IsDeleted = 0);
IF @AcademicModuleId IS NULL
    SET @AcademicModuleId = (SELECT TOP 1 ModuleId FROM dbo.Modules WHERE IsDeleted = 0 ORDER BY ModuleId);

-- Re-enable Attendance page
IF EXISTS (SELECT 1 FROM dbo.Pages WHERE RoutePath = N'/attendance' AND IsDeleted = 0)
BEGIN
    UPDATE dbo.Pages
    SET PageName = N'Attendance', SortOrder = 5, IsActive = 1, UpdatedAt = SYSDATETIME()
    WHERE RoutePath = N'/attendance' AND IsDeleted = 0;
END
ELSE
BEGIN
    INSERT dbo.Pages (ModuleId, PageName, RoutePath, SortOrder, IsActive)
    VALUES (@AcademicModuleId, N'Attendance', N'/attendance', 5, 1);
END;

-- Add Exams page
IF EXISTS (SELECT 1 FROM dbo.Pages WHERE RoutePath = N'/exams' AND IsDeleted = 0)
BEGIN
    UPDATE dbo.Pages
    SET PageName = N'Exams', SortOrder = 6, IsActive = 1, UpdatedAt = SYSDATETIME()
    WHERE RoutePath = N'/exams' AND IsDeleted = 0;
END
ELSE
BEGIN
    INSERT dbo.Pages (ModuleId, PageName, RoutePath, SortOrder, IsActive)
    VALUES (@AcademicModuleId, N'Exams', N'/exams', 6, 1);
END;

UPDATE dbo.Pages SET SortOrder = 7 WHERE RoutePath = N'/masters' AND IsDeleted = 0;
UPDATE dbo.Pages SET SortOrder = 8 WHERE RoutePath = N'/admin/roles' AND IsDeleted = 0;

-- Grant View, Add, Edit, Delete on /attendance and /exams to Super Admin, Admin, Franchise Owner, and Teacher (View/Add/Edit)
INSERT dbo.RolePermissions (RoleId, PageId, PermissionId, IsGranted)
SELECT r.RoleId, p.PageId, perm.PermissionId, 1
FROM dbo.Roles r
CROSS JOIN dbo.Pages p
CROSS JOIN dbo.Permissions perm
WHERE r.IsDeleted = 0
  AND p.IsDeleted = 0
  AND perm.IsDeleted = 0
  AND p.RoutePath IN (N'/attendance', N'/exams')
  AND (
      (r.RoleName IN (N'Super Admin', N'Admin', N'Franchise Owner') AND perm.PermissionName IN (N'View', N'Add', N'Edit', N'Delete'))
      OR (r.RoleName = N'Teacher' AND perm.PermissionName IN (N'View', N'Add', N'Edit'))
  )
  AND NOT EXISTS (
      SELECT 1 FROM dbo.RolePermissions rp
      WHERE rp.RoleId = r.RoleId AND rp.PageId = p.PageId AND rp.PermissionId = perm.PermissionId
  );

UPDATE rp
SET rp.IsGranted = 1, rp.UpdatedAt = SYSDATETIME()
FROM dbo.RolePermissions rp
JOIN dbo.Roles r ON r.RoleId = rp.RoleId
JOIN dbo.Pages p ON p.PageId = rp.PageId
JOIN dbo.Permissions perm ON perm.PermissionId = rp.PermissionId
WHERE p.RoutePath IN (N'/attendance', N'/exams')
  AND (
      (r.RoleName IN (N'Super Admin', N'Admin', N'Franchise Owner') AND perm.PermissionName IN (N'View', N'Add', N'Edit', N'Delete'))
      OR (r.RoleName = N'Teacher' AND perm.PermissionName IN (N'View', N'Add', N'Edit'))
  );
GO

-- Update Role Management page ordering so Attendance and Exams appear neatly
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
            WHEN N'/attendance' THEN 6
            WHEN N'/exams' THEN 7
            WHEN N'/masters' THEN 8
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

-- ============================================================================
-- 2. STUDENT ATTENDANCE TABLE & STORED PROCEDURES
-- ============================================================================
IF OBJECT_ID('dbo.StudentAttendance', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.StudentAttendance (
        AttendanceId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        BranchId bigint NOT NULL,
        BatchId bigint NULL,
        StudentId bigint NOT NULL,
        AttendanceDate date NOT NULL,
        Status nvarchar(20) NOT NULL,
        Remarks nvarchar(250) NULL,
        MarkedBy bigint NOT NULL,
        CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_StudentAttendance_CreatedAt DEFAULT (SYSDATETIME()),
        UpdatedAt datetime2(3) NULL,
        UpdatedBy bigint NULL,
        CONSTRAINT FK_StudentAttendance_Branches FOREIGN KEY (BranchId) REFERENCES dbo.Branches(BranchId),
        CONSTRAINT FK_StudentAttendance_Batches FOREIGN KEY (BatchId) REFERENCES dbo.Batches(BatchId),
        CONSTRAINT FK_StudentAttendance_Students FOREIGN KEY (StudentId) REFERENCES dbo.Students(StudentId),
        CONSTRAINT UQ_StudentAttendance_Student_Date UNIQUE (StudentId, AttendanceDate),
        CONSTRAINT CK_StudentAttendance_Status CHECK (Status IN (N'Present', N'Absent', N'Late', N'Leave'))
    );
    CREATE INDEX IX_StudentAttendance_Branch_Date ON dbo.StudentAttendance(BranchId, AttendanceDate);
    CREATE INDEX IX_StudentAttendance_Batch_Date ON dbo.StudentAttendance(BatchId, AttendanceDate);
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Attendance_GetOptions
    @UserId bigint,
    @BranchId bigint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsGlobal bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0
          AND r.RoleName IN (N'Super Admin', N'Admin')
          AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    SELECT BranchId, BranchName, BranchCode
    FROM dbo.Branches
    WHERE IsActive = 1 AND IsDeleted = 0
      AND (@IsGlobal = 1 OR BranchId = @BranchId)
    ORDER BY BranchName;

    SELECT b.BatchId, b.BranchId, b.CourseId, b.BatchName, c.CourseName, c.CourseCode
    FROM dbo.Batches b
    LEFT JOIN dbo.Courses c ON c.CourseId = b.CourseId
    WHERE b.IsActive = 1 AND b.IsDeleted = 0
      AND (@IsGlobal = 1 OR b.BranchId = @BranchId OR b.BranchId IS NULL)
    ORDER BY b.BatchName;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Attendance_GetSheet
    @UserId bigint,
    @ActorBranchId bigint = NULL,
    @FilterBranchId bigint = NULL,
    @FilterBatchId bigint = NULL,
    @AttendanceDate date,
    @Search nvarchar(150) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsGlobal bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0
          AND r.RoleName IN (N'Super Admin', N'Admin')
          AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    DECLARE @EffectiveBranchId bigint = CASE WHEN @IsGlobal = 1 THEN @FilterBranchId ELSE @ActorBranchId END;
    SET @Search = NULLIF(LTRIM(RTRIM(@Search)), N'');

    SELECT
        s.StudentId,
        s.AdmissionNumber,
        s.RegistrationNumber,
        s.FullName,
        s.Phone,
        s.BranchId,
        br.BranchName,
        s.CourseId,
        c.CourseName,
        c.CourseCode,
        s.BatchId,
        bt.BatchName,
        a.AttendanceId,
        a.Status,
        a.Remarks,
        a.UpdatedAt,
        a.CreatedAt AS MarkedAt,
        ISNULL(st.TotalDays, 0) AS TotalDays,
        ISNULL(st.PresentDays, 0) AS PresentDays,
        ISNULL(st.AbsentDays, 0) AS AbsentDays,
        ISNULL(st.LateDays, 0) AS LateDays,
        ISNULL(st.LeaveDays, 0) AS LeaveDays
    FROM dbo.Students s
    JOIN dbo.Branches br ON br.BranchId = s.BranchId
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    LEFT JOIN dbo.Batches bt ON bt.BatchId = s.BatchId
    LEFT JOIN dbo.StudentAttendance a ON a.StudentId = s.StudentId AND a.AttendanceDate = @AttendanceDate
    OUTER APPLY (
        SELECT
            COUNT(*) AS TotalDays,
            SUM(CASE WHEN sa.Status = N'Present' THEN 1 ELSE 0 END) AS PresentDays,
            SUM(CASE WHEN sa.Status = N'Absent' THEN 1 ELSE 0 END) AS AbsentDays,
            SUM(CASE WHEN sa.Status = N'Late' THEN 1 ELSE 0 END) AS LateDays,
            SUM(CASE WHEN sa.Status = N'Leave' THEN 1 ELSE 0 END) AS LeaveDays
        FROM dbo.StudentAttendance sa
        WHERE sa.StudentId = s.StudentId
    ) st
    WHERE s.IsDeleted = 0
      AND s.IsActive = 1
      AND (@EffectiveBranchId IS NULL OR s.BranchId = @EffectiveBranchId)
      AND (@FilterBatchId IS NULL OR (@FilterBatchId = -1 AND s.BatchId IS NULL) OR s.BatchId = @FilterBatchId)
      AND (
          @Search IS NULL
          OR s.FullName LIKE N'%' + @Search + N'%'
          OR s.AdmissionNumber LIKE N'%' + @Search + N'%'
          OR s.RegistrationNumber LIKE N'%' + @Search + N'%'
          OR s.Phone LIKE N'%' + @Search + N'%'
      )
    ORDER BY br.BranchName, bt.BatchName, s.FullName;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Attendance_UpsertEntry
    @UserId bigint,
    @ActorBranchId bigint = NULL,
    @StudentId bigint,
    @AttendanceDate date,
    @Status nvarchar(20),
    @Remarks nvarchar(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @Status NOT IN (N'Present', N'Absent', N'Late', N'Leave')
        THROW 50040, 'Invalid attendance status. Use Present, Absent, Late, or Leave.', 1;

    DECLARE @IsGlobal bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0
          AND r.RoleName IN (N'Super Admin', N'Admin')
          AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    DECLARE @StudentBranchId bigint, @StudentBatchId bigint;
    SELECT TOP 1 @StudentBranchId = s.BranchId, @StudentBatchId = s.BatchId
    FROM dbo.Students s
    WHERE s.StudentId = @StudentId AND s.IsDeleted = 0;

    IF @StudentBranchId IS NULL
        THROW 50041, 'Student not found.', 1;
    IF @IsGlobal = 0 AND (@ActorBranchId IS NULL OR @StudentBranchId <> @ActorBranchId)
        THROW 50042, 'You can only mark attendance for students in your branch.', 1;

    SET @Remarks = NULLIF(LTRIM(RTRIM(@Remarks)), N'');

    IF EXISTS (SELECT 1 FROM dbo.StudentAttendance WHERE StudentId = @StudentId AND AttendanceDate = @AttendanceDate)
    BEGIN
        UPDATE dbo.StudentAttendance
        SET Status = @Status,
            Remarks = @Remarks,
            BatchId = @StudentBatchId,
            BranchId = @StudentBranchId,
            UpdatedAt = SYSDATETIME(),
            UpdatedBy = @UserId
        WHERE StudentId = @StudentId AND AttendanceDate = @AttendanceDate;
    END
    ELSE
    BEGIN
        INSERT dbo.StudentAttendance (BranchId, BatchId, StudentId, AttendanceDate, Status, Remarks, MarkedBy)
        VALUES (@StudentBranchId, @StudentBatchId, @StudentId, @AttendanceDate, @Status, @Remarks, @UserId);
    END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Attendance_GetSummaryReport
    @UserId bigint,
    @ActorBranchId bigint = NULL,
    @FilterBranchId bigint = NULL,
    @FilterBatchId bigint = NULL,
    @FromDate date,
    @ToDate date,
    @Search nvarchar(150) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsGlobal bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0
          AND r.RoleName IN (N'Super Admin', N'Admin')
          AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    DECLARE @EffectiveBranchId bigint = CASE WHEN @IsGlobal = 1 THEN @FilterBranchId ELSE @ActorBranchId END;
    SET @Search = NULLIF(LTRIM(RTRIM(@Search)), N'');

    SELECT
        s.StudentId,
        s.AdmissionNumber,
        s.RegistrationNumber,
        s.FullName,
        br.BranchName,
        c.CourseName,
        c.CourseCode,
        bt.BatchName,
        COUNT(a.AttendanceId) AS TotalMarked,
        SUM(CASE WHEN a.Status = N'Present' THEN 1 ELSE 0 END) AS PresentDays,
        SUM(CASE WHEN a.Status = N'Absent' THEN 1 ELSE 0 END) AS AbsentDays,
        SUM(CASE WHEN a.Status = N'Late' THEN 1 ELSE 0 END) AS LateDays,
        SUM(CASE WHEN a.Status = N'Leave' THEN 1 ELSE 0 END) AS LeaveDays,
        CAST(CASE
            WHEN COUNT(a.AttendanceId) > 0
                THEN ROUND((SUM(CASE WHEN a.Status IN (N'Present', N'Late') THEN 1.0 ELSE 0.0 END) * 100.0) / COUNT(a.AttendanceId), 1)
            ELSE 0.0
        END AS decimal(5,1)) AS AttendancePercent
    FROM dbo.Students s
    JOIN dbo.Branches br ON br.BranchId = s.BranchId
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    LEFT JOIN dbo.Batches bt ON bt.BatchId = s.BatchId
    LEFT JOIN dbo.StudentAttendance a
        ON a.StudentId = s.StudentId
       AND a.AttendanceDate BETWEEN @FromDate AND @ToDate
    WHERE s.IsDeleted = 0
      AND (@EffectiveBranchId IS NULL OR s.BranchId = @EffectiveBranchId)
      AND (@FilterBatchId IS NULL OR (@FilterBatchId = -1 AND s.BatchId IS NULL) OR s.BatchId = @FilterBatchId)
      AND (
          @Search IS NULL
          OR s.FullName LIKE N'%' + @Search + N'%'
          OR s.AdmissionNumber LIKE N'%' + @Search + N'%'
          OR s.RegistrationNumber LIKE N'%' + @Search + N'%'
      )
    GROUP BY s.StudentId, s.AdmissionNumber, s.RegistrationNumber, s.FullName, br.BranchName, c.CourseName, c.CourseCode, bt.BatchName
    ORDER BY br.BranchName, s.FullName;
END;
GO

-- ============================================================================
-- 3. EXAMS, MCQ QUESTIONS, ATTEMPTS & STUDENT AUTH PROCEDURES
-- ============================================================================
IF OBJECT_ID('dbo.Exams', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Exams (
        ExamId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        Title nvarchar(200) NOT NULL,
        Description nvarchar(1000) NULL,
        CourseId bigint NULL,
        BranchId bigint NULL,
        DurationMinutes int NOT NULL CONSTRAINT DF_Exams_DurationMinutes DEFAULT (30),
        PassPercentage decimal(5,2) NOT NULL CONSTRAINT DF_Exams_PassPercentage DEFAULT (40.00),
        IsPublished bit NOT NULL CONSTRAINT DF_Exams_IsPublished DEFAULT (0),
        IsDeleted bit NOT NULL CONSTRAINT DF_Exams_IsDeleted DEFAULT (0),
        CreatedBy bigint NOT NULL,
        CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_Exams_CreatedAt DEFAULT (SYSDATETIME()),
        UpdatedAt datetime2(3) NULL,
        UpdatedBy bigint NULL,
        CONSTRAINT FK_Exams_Courses FOREIGN KEY (CourseId) REFERENCES dbo.Courses(CourseId),
        CONSTRAINT FK_Exams_Branches FOREIGN KEY (BranchId) REFERENCES dbo.Branches(BranchId)
    );
END;
GO

IF OBJECT_ID('dbo.ExamQuestions', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.ExamQuestions (
        QuestionId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        ExamId bigint NOT NULL,
        QuestionText nvarchar(1500) NOT NULL,
        OptionA nvarchar(500) NOT NULL,
        OptionB nvarchar(500) NOT NULL,
        OptionC nvarchar(500) NOT NULL,
        OptionD nvarchar(500) NOT NULL,
        CorrectOption nchar(1) NOT NULL,
        Marks int NOT NULL CONSTRAINT DF_ExamQuestions_Marks DEFAULT (1),
        SortOrder int NOT NULL CONSTRAINT DF_ExamQuestions_SortOrder DEFAULT (1),
        IsDeleted bit NOT NULL CONSTRAINT DF_ExamQuestions_IsDeleted DEFAULT (0),
        CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_ExamQuestions_CreatedAt DEFAULT (SYSDATETIME()),
        CONSTRAINT FK_ExamQuestions_Exams FOREIGN KEY (ExamId) REFERENCES dbo.Exams(ExamId),
        CONSTRAINT CK_ExamQuestions_CorrectOption CHECK (CorrectOption IN (N'A', N'B', N'C', N'D'))
    );
    CREATE INDEX IX_ExamQuestions_Exam ON dbo.ExamQuestions(ExamId, SortOrder);
END;
GO

IF OBJECT_ID('dbo.StudentExamAttempts', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.StudentExamAttempts (
        AttemptId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        ExamId bigint NOT NULL,
        StudentId bigint NOT NULL,
        BranchId bigint NOT NULL,
        Status nvarchar(20) NOT NULL,
        TotalQuestions int NOT NULL CONSTRAINT DF_StudentExamAttempts_TotalQ DEFAULT (0),
        CorrectAnswers int NOT NULL CONSTRAINT DF_StudentExamAttempts_Correct DEFAULT (0),
        TotalMarks int NOT NULL CONSTRAINT DF_StudentExamAttempts_TotalMarks DEFAULT (0),
        ObtainedMarks int NOT NULL CONSTRAINT DF_StudentExamAttempts_ObtainedMarks DEFAULT (0),
        Percentage decimal(5,2) NOT NULL CONSTRAINT DF_StudentExamAttempts_Pct DEFAULT (0),
        Passed bit NOT NULL CONSTRAINT DF_StudentExamAttempts_Passed DEFAULT (0),
        StartedAt datetime2(3) NOT NULL CONSTRAINT DF_StudentExamAttempts_Started DEFAULT (SYSDATETIME()),
        SubmittedAt datetime2(3) NULL,
        CONSTRAINT FK_StudentExamAttempts_Exams FOREIGN KEY (ExamId) REFERENCES dbo.Exams(ExamId),
        CONSTRAINT FK_StudentExamAttempts_Students FOREIGN KEY (StudentId) REFERENCES dbo.Students(StudentId),
        CONSTRAINT FK_StudentExamAttempts_Branches FOREIGN KEY (BranchId) REFERENCES dbo.Branches(BranchId)
    );
    CREATE INDEX IX_StudentExamAttempts_Exam_Student ON dbo.StudentExamAttempts(ExamId, StudentId);
END;
GO

IF OBJECT_ID('dbo.StudentExamAnswers', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.StudentExamAnswers (
        AnswerId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        AttemptId bigint NOT NULL,
        QuestionId bigint NOT NULL,
        SelectedOption nchar(1) NULL,
        IsCorrect bit NOT NULL CONSTRAINT DF_StudentExamAnswers_IsCorrect DEFAULT (0),
        MarksAwarded int NOT NULL CONSTRAINT DF_StudentExamAnswers_Marks DEFAULT (0),
        CONSTRAINT FK_StudentExamAnswers_Attempts FOREIGN KEY (AttemptId) REFERENCES dbo.StudentExamAttempts(AttemptId),
        CONSTRAINT FK_StudentExamAnswers_Questions FOREIGN KEY (QuestionId) REFERENCES dbo.ExamQuestions(QuestionId),
        CONSTRAINT UQ_StudentExamAnswers_Attempt_Question UNIQUE (AttemptId, QuestionId)
    );
END;
GO

-- Student login lookup by AdmissionNumber, RegistrationNumber, Email, or Phone
CREATE OR ALTER PROCEDURE dbo.sp_Student_GetForLogin
    @Identifier nvarchar(255)
AS
BEGIN
    SET NOCOUNT ON;
    SET @Identifier = LTRIM(RTRIM(@Identifier));

    SELECT TOP 1
        s.StudentId,
        s.BranchId,
        b.BranchName,
        s.CourseId,
        c.CourseName,
        c.CourseCode,
        s.AdmissionNumber,
        s.RegistrationNumber,
        s.FullName,
        s.Email,
        s.Phone,
        s.PasswordHash,
        s.IsActive,
        s.IsDeleted
    FROM dbo.Students s
    JOIN dbo.Branches b ON b.BranchId = s.BranchId
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    WHERE s.IsDeleted = 0
      AND (
          s.AdmissionNumber = @Identifier
          OR s.RegistrationNumber = @Identifier
          OR s.Email = @Identifier
          OR s.Phone = @Identifier
      )
    ORDER BY s.StudentId DESC;
END;
GO

-- Allow Admin / Staff to set or reset a student's exam portal password
CREATE OR ALTER PROCEDURE dbo.sp_Student_SetPassword
    @StudentId bigint,
    @PasswordHash nvarchar(500),
    @ActorUserId bigint,
    @ActorBranchId bigint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsGlobal bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @ActorUserId AND ur.IsDeleted = 0
          AND r.RoleName IN (N'Super Admin', N'Admin')
          AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    DECLARE @StudentBranchId bigint = (SELECT TOP 1 BranchId FROM dbo.Students WHERE StudentId = @StudentId AND IsDeleted = 0);
    IF @StudentBranchId IS NULL
        THROW 50043, 'Student not found.', 1;
    IF @IsGlobal = 0 AND (@ActorBranchId IS NULL OR @StudentBranchId <> @ActorBranchId)
        THROW 50044, 'You can only update passwords for students in your branch.', 1;

    UPDATE dbo.Students
    SET PasswordHash = @PasswordHash,
        UpdatedAt = SYSDATETIME(),
        UpdatedBy = @ActorUserId
    WHERE StudentId = @StudentId;
END;
GO

-- Admin: List exams
CREATE OR ALTER PROCEDURE dbo.sp_Exam_GetAll
    @UserId bigint,
    @ActorBranchId bigint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsGlobal bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0
          AND r.RoleName IN (N'Super Admin', N'Admin')
          AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    SELECT
        e.ExamId,
        e.Title,
        e.Description,
        e.CourseId,
        c.CourseName,
        c.CourseCode,
        e.BranchId,
        b.BranchName,
        e.DurationMinutes,
        e.PassPercentage,
        e.IsPublished,
        e.CreatedAt,
        ISNULL(q.QuestionCount, 0) AS QuestionCount,
        ISNULL(q.TotalMarks, 0) AS TotalMarks,
        ISNULL(atp.AttemptCount, 0) AS AttemptCount,
        ISNULL(atp.PassedCount, 0) AS PassedCount
    FROM dbo.Exams e
    LEFT JOIN dbo.Courses c ON c.CourseId = e.CourseId
    LEFT JOIN dbo.Branches b ON b.BranchId = e.BranchId
    OUTER APPLY (
        SELECT COUNT(*) AS QuestionCount, ISNULL(SUM(Marks), 0) AS TotalMarks
        FROM dbo.ExamQuestions eq
        WHERE eq.ExamId = e.ExamId AND eq.IsDeleted = 0
    ) q
    OUTER APPLY (
        SELECT COUNT(*) AS AttemptCount,
               SUM(CASE WHEN a.Status = N'Completed' AND a.Passed = 1 THEN 1 ELSE 0 END) AS PassedCount
        FROM dbo.StudentExamAttempts a
        WHERE a.ExamId = e.ExamId
    ) atp
    WHERE e.IsDeleted = 0
      AND (@IsGlobal = 1 OR e.BranchId IS NULL OR e.BranchId = @ActorBranchId)
    ORDER BY e.CreatedAt DESC, e.ExamId DESC;
END;
GO

-- Admin: Create or Update exam
CREATE OR ALTER PROCEDURE dbo.sp_Exam_Save
    @ExamId bigint = NULL,
    @Title nvarchar(200),
    @Description nvarchar(1000) = NULL,
    @CourseId bigint = NULL,
    @BranchId bigint = NULL,
    @DurationMinutes int = 30,
    @PassPercentage decimal(5,2) = 40.00,
    @IsPublished bit = 0,
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    IF @DurationMinutes < 1 SET @DurationMinutes = 30;
    IF @PassPercentage < 0 OR @PassPercentage > 100 SET @PassPercentage = 40;

    IF @ExamId IS NULL OR @ExamId <= 0
    BEGIN
        INSERT dbo.Exams (Title, Description, CourseId, BranchId, DurationMinutes, PassPercentage, IsPublished, CreatedBy)
        VALUES (LTRIM(RTRIM(@Title)), NULLIF(LTRIM(RTRIM(@Description)), N''), @CourseId, @BranchId, @DurationMinutes, @PassPercentage, @IsPublished, @ActorUserId);
        SELECT CAST(SCOPE_IDENTITY() AS bigint) AS ExamId;
    END
    ELSE
    BEGIN
        UPDATE dbo.Exams
        SET Title = LTRIM(RTRIM(@Title)),
            Description = NULLIF(LTRIM(RTRIM(@Description)), N''),
            CourseId = @CourseId,
            BranchId = @BranchId,
            DurationMinutes = @DurationMinutes,
            PassPercentage = @PassPercentage,
            IsPublished = @IsPublished,
            UpdatedAt = SYSDATETIME(),
            UpdatedBy = @ActorUserId
        WHERE ExamId = @ExamId AND IsDeleted = 0;
        SELECT @ExamId AS ExamId;
    END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Exam_Delete
    @ExamId bigint,
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Exams
    SET IsDeleted = 1, IsPublished = 0, UpdatedAt = SYSDATETIME(), UpdatedBy = @ActorUserId
    WHERE ExamId = @ExamId AND IsDeleted = 0;
END;
GO

-- Admin: Get questions for an exam
CREATE OR ALTER PROCEDURE dbo.sp_Exam_GetQuestions
    @ExamId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SELECT QuestionId, ExamId, QuestionText, OptionA, OptionB, OptionC, OptionD, CorrectOption, Marks, SortOrder
    FROM dbo.ExamQuestions
    WHERE ExamId = @ExamId AND IsDeleted = 0
    ORDER BY SortOrder, QuestionId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Exam_SaveQuestion
    @QuestionId bigint = NULL,
    @ExamId bigint,
    @QuestionText nvarchar(1500),
    @OptionA nvarchar(500),
    @OptionB nvarchar(500),
    @OptionC nvarchar(500),
    @OptionD nvarchar(500),
    @CorrectOption nchar(1),
    @Marks int = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET @CorrectOption = UPPER(LTRIM(RTRIM(@CorrectOption)));
    IF @CorrectOption NOT IN (N'A', N'B', N'C', N'D')
        THROW 50045, 'CorrectOption must be A, B, C, or D.', 1;
    IF @Marks < 1 SET @Marks = 1;

    IF @QuestionId IS NULL OR @QuestionId <= 0
    BEGIN
        DECLARE @NextOrder int = ISNULL((SELECT MAX(SortOrder) FROM dbo.ExamQuestions WHERE ExamId = @ExamId AND IsDeleted = 0), 0) + 1;
        INSERT dbo.ExamQuestions (ExamId, QuestionText, OptionA, OptionB, OptionC, OptionD, CorrectOption, Marks, SortOrder)
        VALUES (@ExamId, LTRIM(RTRIM(@QuestionText)), LTRIM(RTRIM(@OptionA)), LTRIM(RTRIM(@OptionB)), LTRIM(RTRIM(@OptionC)), LTRIM(RTRIM(@OptionD)), @CorrectOption, @Marks, @NextOrder);
        SELECT CAST(SCOPE_IDENTITY() AS bigint) AS QuestionId;
    END
    ELSE
    BEGIN
        UPDATE dbo.ExamQuestions
        SET QuestionText = LTRIM(RTRIM(@QuestionText)),
            OptionA = LTRIM(RTRIM(@OptionA)),
            OptionB = LTRIM(RTRIM(@OptionB)),
            OptionC = LTRIM(RTRIM(@OptionC)),
            OptionD = LTRIM(RTRIM(@OptionD)),
            CorrectOption = @CorrectOption,
            Marks = @Marks
        WHERE QuestionId = @QuestionId AND ExamId = @ExamId AND IsDeleted = 0;
        SELECT @QuestionId AS QuestionId;
    END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Exam_DeleteQuestion
    @QuestionId bigint
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.ExamQuestions SET IsDeleted = 1 WHERE QuestionId = @QuestionId;
END;
GO

-- Admin: View all student exam attempts / statuses
CREATE OR ALTER PROCEDURE dbo.sp_Exam_GetAttemptStatuses
    @UserId bigint,
    @ActorBranchId bigint = NULL,
    @ExamId bigint = NULL,
    @Search nvarchar(150) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsGlobal bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0
          AND r.RoleName IN (N'Super Admin', N'Admin')
          AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    SET @Search = NULLIF(LTRIM(RTRIM(@Search)), N'');

    SELECT
        a.AttemptId,
        a.ExamId,
        e.Title AS ExamTitle,
        a.StudentId,
        s.AdmissionNumber,
        s.RegistrationNumber,
        s.FullName AS StudentName,
        s.Phone,
        b.BranchName,
        c.CourseName,
        c.CourseCode,
        a.Status,
        a.TotalQuestions,
        a.CorrectAnswers,
        a.TotalMarks,
        a.ObtainedMarks,
        a.Percentage,
        a.Passed,
        a.StartedAt,
        a.SubmittedAt
    FROM dbo.StudentExamAttempts a
    JOIN dbo.Exams e ON e.ExamId = a.ExamId
    JOIN dbo.Students s ON s.StudentId = a.StudentId
    JOIN dbo.Branches b ON b.BranchId = a.BranchId
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    WHERE (@IsGlobal = 1 OR a.BranchId = @ActorBranchId)
      AND (@ExamId IS NULL OR a.ExamId = @ExamId)
      AND (
          @Search IS NULL
          OR s.FullName LIKE N'%' + @Search + N'%'
          OR s.AdmissionNumber LIKE N'%' + @Search + N'%'
          OR s.RegistrationNumber LIKE N'%' + @Search + N'%'
          OR e.Title LIKE N'%' + @Search + N'%'
      )
    ORDER BY COALESCE(a.SubmittedAt, a.StartedAt) DESC, a.AttemptId DESC;
END;
GO

-- Student: Get available published exams + student's latest attempt status
CREATE OR ALTER PROCEDURE dbo.sp_StudentExam_GetAvailable
    @StudentId bigint
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @BranchId bigint, @CourseId bigint;
    SELECT TOP 1 @BranchId = BranchId, @CourseId = CourseId
    FROM dbo.Students WHERE StudentId = @StudentId AND IsDeleted = 0;

    SELECT
        e.ExamId,
        e.Title,
        e.Description,
        e.CourseId,
        c.CourseName,
        c.CourseCode,
        e.DurationMinutes,
        e.PassPercentage,
        q.QuestionCount,
        q.TotalMarks,
        att.AttemptId AS LatestAttemptId,
        att.Status AS LatestStatus,
        att.ObtainedMarks AS LatestObtainedMarks,
        att.TotalMarks AS LatestTotalMarks,
        att.Percentage AS LatestPercentage,
        att.Passed AS LatestPassed,
        att.SubmittedAt AS LatestSubmittedAt
    FROM dbo.Exams e
    LEFT JOIN dbo.Courses c ON c.CourseId = e.CourseId
    CROSS APPLY (
        SELECT COUNT(*) AS QuestionCount, ISNULL(SUM(Marks), 0) AS TotalMarks
        FROM dbo.ExamQuestions eq
        WHERE eq.ExamId = e.ExamId AND eq.IsDeleted = 0
    ) q
    OUTER APPLY (
        SELECT TOP 1 AttemptId, Status, ObtainedMarks, TotalMarks, Percentage, Passed, SubmittedAt
        FROM dbo.StudentExamAttempts sa
        WHERE sa.ExamId = e.ExamId AND sa.StudentId = @StudentId
        ORDER BY sa.AttemptId DESC
    ) att
    WHERE e.IsDeleted = 0
      AND e.IsPublished = 1
      AND q.QuestionCount > 0
      AND (e.BranchId IS NULL OR e.BranchId = @BranchId)
      AND (e.CourseId IS NULL OR e.CourseId = @CourseId)
    ORDER BY e.CreatedAt DESC, e.ExamId DESC;
END;
GO

-- Student: Start exam attempt (returns attempt + questions without revealing CorrectOption)
CREATE OR ALTER PROCEDURE dbo.sp_StudentExam_Start
    @ExamId bigint,
    @StudentId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @BranchId bigint, @CourseId bigint;
    SELECT TOP 1 @BranchId = BranchId, @CourseId = CourseId
    FROM dbo.Students WHERE StudentId = @StudentId AND IsDeleted = 0 AND IsActive = 1;
    IF @BranchId IS NULL
        THROW 50046, 'Active student account not found.', 1;

    IF NOT EXISTS (
        SELECT 1 FROM dbo.Exams e
        WHERE e.ExamId = @ExamId AND e.IsDeleted = 0 AND e.IsPublished = 1
          AND (e.BranchId IS NULL OR e.BranchId = @BranchId)
          AND (e.CourseId IS NULL OR e.CourseId = @CourseId)
    )
        THROW 50047, 'This exam is not available for your account.', 1;

    DECLARE @TotalQuestions int, @TotalMarks int;
    SELECT @TotalQuestions = COUNT(*), @TotalMarks = ISNULL(SUM(Marks), 0)
    FROM dbo.ExamQuestions WHERE ExamId = @ExamId AND IsDeleted = 0;

    IF @TotalQuestions = 0
        THROW 50048, 'This exam has no questions yet.', 1;

    -- Reuse an existing InProgress attempt if present
    DECLARE @AttemptId bigint = (
        SELECT TOP 1 AttemptId
        FROM dbo.StudentExamAttempts
        WHERE ExamId = @ExamId AND StudentId = @StudentId AND Status = N'InProgress'
        ORDER BY AttemptId DESC
    );

    IF @AttemptId IS NULL
    BEGIN
        INSERT dbo.StudentExamAttempts (ExamId, StudentId, BranchId, Status, TotalQuestions, TotalMarks)
        VALUES (@ExamId, @StudentId, @BranchId, N'InProgress', @TotalQuestions, @TotalMarks);
        SET @AttemptId = SCOPE_IDENTITY();
    END;

    SELECT
        a.AttemptId,
        e.ExamId,
        e.Title,
        e.Description,
        e.DurationMinutes,
        e.PassPercentage,
        a.TotalQuestions,
        a.TotalMarks,
        a.StartedAt
    FROM dbo.StudentExamAttempts a
    JOIN dbo.Exams e ON e.ExamId = a.ExamId
    WHERE a.AttemptId = @AttemptId;

    SELECT QuestionId, ExamId, QuestionText, OptionA, OptionB, OptionC, OptionD, Marks, SortOrder
    FROM dbo.ExamQuestions
    WHERE ExamId = @ExamId AND IsDeleted = 0
    ORDER BY SortOrder, QuestionId;
END;
GO

-- Student: Submit answers JSON [{ "questionId": 1, "selectedOption": "A" }] and grade immediately
CREATE OR ALTER PROCEDURE dbo.sp_StudentExam_Submit
    @AttemptId bigint,
    @StudentId bigint,
    @AnswersJson nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRAN;

        DECLARE @ExamId bigint, @Status nvarchar(20), @PassPercentage decimal(5,2);
        SELECT TOP 1 @ExamId = a.ExamId, @Status = a.Status, @PassPercentage = e.PassPercentage
        FROM dbo.StudentExamAttempts a
        JOIN dbo.Exams e ON e.ExamId = a.ExamId
        WHERE a.AttemptId = @AttemptId AND a.StudentId = @StudentId;

        IF @ExamId IS NULL
            THROW 50049, 'Exam attempt not found.', 1;
        IF @Status = N'Completed'
            THROW 50050, 'This exam attempt has already been submitted.', 1;

        DELETE FROM dbo.StudentExamAnswers WHERE AttemptId = @AttemptId;

        ;WITH Submitted AS (
            SELECT
                TRY_CAST(JSON_VALUE(j.value, '$.questionId') AS bigint) AS QuestionId,
                UPPER(NULLIF(LTRIM(RTRIM(JSON_VALUE(j.value, '$.selectedOption'))), N'')) AS SelectedOption
            FROM OPENJSON(COALESCE(NULLIF(@AnswersJson, N''), N'[]')) j
        )
        INSERT dbo.StudentExamAnswers (AttemptId, QuestionId, SelectedOption, IsCorrect, MarksAwarded)
        SELECT
            @AttemptId,
            q.QuestionId,
            CASE WHEN s.SelectedOption IN (N'A', N'B', N'C', N'D') THEN s.SelectedOption ELSE NULL END,
            CASE WHEN s.SelectedOption = q.CorrectOption THEN 1 ELSE 0 END,
            CASE WHEN s.SelectedOption = q.CorrectOption THEN q.Marks ELSE 0 END
        FROM dbo.ExamQuestions q
        LEFT JOIN Submitted s ON s.QuestionId = q.QuestionId
        WHERE q.ExamId = @ExamId AND q.IsDeleted = 0;

        DECLARE @TotalQuestions int = 0, @CorrectAnswers int = 0, @TotalMarks int = 0, @ObtainedMarks int = 0;
        SELECT
            @TotalQuestions = COUNT(*),
            @CorrectAnswers = SUM(CASE WHEN ans.IsCorrect = 1 THEN 1 ELSE 0 END),
            @TotalMarks = ISNULL(SUM(q.Marks), 0),
            @ObtainedMarks = ISNULL(SUM(ans.MarksAwarded), 0)
        FROM dbo.ExamQuestions q
        LEFT JOIN dbo.StudentExamAnswers ans ON ans.AttemptId = @AttemptId AND ans.QuestionId = q.QuestionId
        WHERE q.ExamId = @ExamId AND q.IsDeleted = 0;

        DECLARE @Pct decimal(5,2) = CASE WHEN @TotalMarks > 0 THEN ROUND((@ObtainedMarks * 100.0) / @TotalMarks, 2) ELSE 0 END;
        DECLARE @Passed bit = CASE WHEN @Pct >= @PassPercentage THEN 1 ELSE 0 END;

        UPDATE dbo.StudentExamAttempts
        SET Status = N'Completed',
            TotalQuestions = @TotalQuestions,
            CorrectAnswers = @CorrectAnswers,
            TotalMarks = @TotalMarks,
            ObtainedMarks = @ObtainedMarks,
            Percentage = @Pct,
            Passed = @Passed,
            SubmittedAt = SYSDATETIME()
        WHERE AttemptId = @AttemptId;

        COMMIT TRAN;

        EXEC dbo.sp_StudentExam_GetResult @AttemptId = @AttemptId, @StudentId = @StudentId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

-- Student: View score & detailed answer review for a submitted attempt
CREATE OR ALTER PROCEDURE dbo.sp_StudentExam_GetResult
    @AttemptId bigint,
    @StudentId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        a.AttemptId,
        a.ExamId,
        e.Title AS ExamTitle,
        e.PassPercentage,
        a.Status,
        a.TotalQuestions,
        a.CorrectAnswers,
        a.TotalMarks,
        a.ObtainedMarks,
        a.Percentage,
        a.Passed,
        a.StartedAt,
        a.SubmittedAt
    FROM dbo.StudentExamAttempts a
    JOIN dbo.Exams e ON e.ExamId = a.ExamId
    WHERE a.AttemptId = @AttemptId AND a.StudentId = @StudentId;

    SELECT
        q.QuestionId,
        q.QuestionText,
        q.OptionA,
        q.OptionB,
        q.OptionC,
        q.OptionD,
        q.CorrectOption,
        q.Marks,
        ans.SelectedOption,
        ISNULL(ans.IsCorrect, 0) AS IsCorrect,
        ISNULL(ans.MarksAwarded, 0) AS MarksAwarded
    FROM dbo.ExamQuestions q
    JOIN dbo.StudentExamAttempts a ON a.ExamId = q.ExamId AND a.AttemptId = @AttemptId AND a.StudentId = @StudentId
    LEFT JOIN dbo.StudentExamAnswers ans ON ans.AttemptId = a.AttemptId AND ans.QuestionId = q.QuestionId
    WHERE q.IsDeleted = 0
    ORDER BY q.SortOrder, q.QuestionId;
END;
GO

-- Student: History of own exam attempts
CREATE OR ALTER PROCEDURE dbo.sp_StudentExam_GetMyAttempts
    @StudentId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        a.AttemptId,
        a.ExamId,
        e.Title AS ExamTitle,
        e.PassPercentage,
        a.Status,
        a.TotalQuestions,
        a.CorrectAnswers,
        a.TotalMarks,
        a.ObtainedMarks,
        a.Percentage,
        a.Passed,
        a.StartedAt,
        a.SubmittedAt
    FROM dbo.StudentExamAttempts a
    JOIN dbo.Exams e ON e.ExamId = a.ExamId
    WHERE a.StudentId = @StudentId
    ORDER BY COALESCE(a.SubmittedAt, a.StartedAt) DESC, a.AttemptId DESC;
END;
GO
GO
