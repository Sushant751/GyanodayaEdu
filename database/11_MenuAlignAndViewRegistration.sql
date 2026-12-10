USE GyanodayaAcademy;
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
