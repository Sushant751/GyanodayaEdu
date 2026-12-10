/*
Gyanodaya Academy - SQL Server baseline
Target: SQL Server 2022+
This script is idempotent and creates the authentication, RBAC,
branch/franchise, academic, admission, and financial foundation.
*/
SET NOCOUNT ON;
GO

IF DB_ID(N'GyanodayaAcademy') IS NULL
BEGIN
    CREATE DATABASE GyanodayaAcademy;
END;
GO
USE GyanodayaAcademy;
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
