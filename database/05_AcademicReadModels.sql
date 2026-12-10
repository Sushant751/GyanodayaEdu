USE GyanodayaAcademy;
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
