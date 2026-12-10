USE GyanodayaAcademy;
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
