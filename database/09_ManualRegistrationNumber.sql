USE GyanodayaAcademy;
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
