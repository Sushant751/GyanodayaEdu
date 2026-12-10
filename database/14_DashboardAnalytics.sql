USE GyanodayaAcademy;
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
