USE GyanodayaAcademy;
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- 1. Add VerificationKey column to dbo.CertificateRequests
IF COL_LENGTH('dbo.CertificateRequests', 'VerificationKey') IS NULL
    ALTER TABLE dbo.CertificateRequests ADD VerificationKey nvarchar(32) NULL;
GO

-- 2. Backfill existing records with a unique key if already Issued or Approved
UPDATE dbo.CertificateRequests
SET VerificationKey = UPPER(N'KEY-' + SUBSTRING(REPLACE(CONVERT(nvarchar(36), NEWID()), N'-', N''), 1, 12))
WHERE VerificationKey IS NULL
  AND IsDeleted = 0
  AND Status IN (N'Approved', N'Issued');
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'UX_CertificateRequests_VerificationKey'
      AND object_id = OBJECT_ID('dbo.CertificateRequests')
)
BEGIN
    CREATE UNIQUE INDEX UX_CertificateRequests_VerificationKey
        ON dbo.CertificateRequests(VerificationKey)
        WHERE VerificationKey IS NOT NULL AND IsDeleted = 0;
END;
GO

-- 3. Update sp_Student_GetPaged to include VerificationKey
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

-- 4. Update sp_Certificate_GetRequests to include VerificationKey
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
        cr.VerificationKey,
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
          OR cr.VerificationKey LIKE N'%' + @Search + N'%'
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

-- 5. Update sp_Certificate_GetGenerationData to include VerificationKey
CREATE OR ALTER PROCEDURE dbo.sp_Certificate_GetGenerationData
    @CertificateRequestId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1
        cr.CertificateRequestId,
        cr.Status,
        cr.CertificateNumber,
        cr.VerificationKey,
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

-- 6. Update sp_Certificate_Review to pre-assign unique VerificationKey on Approval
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

        DECLARE @CurrentStatus nvarchar(30), @BranchId bigint, @ExistingKey nvarchar(32);
        SELECT TOP 1 @CurrentStatus = Status, @BranchId = BranchId, @ExistingKey = VerificationKey
        FROM dbo.CertificateRequests
        WHERE CertificateRequestId = @CertificateRequestId AND IsDeleted = 0;

        IF @CurrentStatus IS NULL
            THROW 50032, 'Certificate request not found.', 1;
        IF @CurrentStatus <> N'Pending'
            THROW 50033, 'Only pending certificate requests can be approved or rejected.', 1;

        DECLARE @NextStatus nvarchar(30) = CASE WHEN @Approve = 1 THEN N'Approved' ELSE N'Rejected' END;
        DECLARE @VerKey nvarchar(32) = CASE
            WHEN @Approve = 1 THEN COALESCE(@ExistingKey, UPPER(N'KEY-' + SUBSTRING(REPLACE(CONVERT(nvarchar(36), NEWID()), N'-', N''), 1, 12)))
            ELSE @ExistingKey
        END;

        UPDATE dbo.CertificateRequests
        SET Status = @NextStatus,
            VerificationKey = @VerKey,
            ApprovedByUserId = @ActorUserId,
            ApprovedAt = SYSUTCDATETIME(),
            Remarks = COALESCE(NULLIF(LTRIM(RTRIM(@Remarks)), N''), Remarks)
        WHERE CertificateRequestId = @CertificateRequestId;

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, BranchId, AfterJson)
        VALUES(@ActorUserId, @NextStatus, N'CertificateRequest', CONVERT(nvarchar(100), @CertificateRequestId), @BranchId,
               (SELECT @CertificateRequestId AS CertificateRequestId, @NextStatus AS Status, @VerKey AS VerificationKey FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));

        COMMIT TRAN;
        SELECT @NextStatus AS Status;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

-- 7. Update sp_Certificate_Issue to persist and return VerificationKey
CREATE OR ALTER PROCEDURE dbo.sp_Certificate_Issue
    @CertificateRequestId bigint,
    @CertificateSource nvarchar(20),
    @CertificateFileName nvarchar(255),
    @CertificateContentType nvarchar(100),
    @CertificateData varbinary(max),
    @VerificationKey nvarchar(32) = NULL,
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRAN;

        DECLARE @CurrentStatus nvarchar(30), @ExistingNumber nvarchar(60), @ExistingKey nvarchar(32), @BranchId bigint;
        SELECT TOP 1
            @CurrentStatus = Status,
            @ExistingNumber = CertificateNumber,
            @ExistingKey = VerificationKey,
            @BranchId = BranchId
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

        DECLARE @FinalKey nvarchar(32) = COALESCE(
            NULLIF(LTRIM(RTRIM(@VerificationKey)), N''),
            @ExistingKey,
            UPPER(N'KEY-' + SUBSTRING(REPLACE(CONVERT(nvarchar(36), NEWID()), N'-', N''), 1, 12))
        );

        UPDATE dbo.CertificateRequests
        SET Status = N'Issued',
            CertificateNumber = @CertNumber,
            VerificationKey = @FinalKey,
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
                       @FinalKey AS VerificationKey, @CertificateSource AS CertificateSource,
                       @CertificateFileName AS CertificateFileName
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));

        COMMIT TRAN;
        SELECT @CertificateRequestId AS CertificateRequestId,
               @CertNumber AS CertificateNumber,
               @FinalKey AS VerificationKey,
               @CertificateFileName AS CertificateFileName;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

-- 8. Update sp_Public_VerifyCertificate to verify by VerificationKey (and fallback IDs) and return VerificationKey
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
        cr.VerificationKey,
        cr.IssuedAt
    FROM dbo.Students s
    JOIN dbo.Branches b ON b.BranchId = s.BranchId AND b.IsDeleted = 0
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    LEFT JOIN dbo.CertificateRequests cr ON cr.StudentId = s.StudentId AND cr.IsDeleted = 0
    WHERE s.IsDeleted = 0
      AND (
          cr.VerificationKey = @Code
          OR cr.CertificateNumber = @Code
          OR s.AdmissionNumber = @Code
          OR s.RegistrationNumber = @Code
      )
    ORDER BY cr.CertificateRequestId DESC;
END;
GO
