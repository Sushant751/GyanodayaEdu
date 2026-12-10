USE GyanodayaAcademy;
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
