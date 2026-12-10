USE GyanodayaAcademy;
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
