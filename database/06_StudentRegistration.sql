USE GyanodayaAcademy;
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
