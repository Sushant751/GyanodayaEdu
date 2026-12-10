USE GyanodayaAcademy;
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
