USE GyanodayaAcademy;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF COL_LENGTH(N'dbo.Admissions', N'AlternativePhone') IS NULL
    ALTER TABLE dbo.Admissions ADD AlternativePhone nvarchar(30) NULL;
IF COL_LENGTH(N'dbo.Admissions', N'Address') IS NULL
    ALTER TABLE dbo.Admissions ADD Address nvarchar(500) NULL;
IF COL_LENGTH(N'dbo.Admissions', N'Remarks') IS NULL
    ALTER TABLE dbo.Admissions ADD Remarks nvarchar(1000) NULL;
GO

-- Register /enquiries page in RBAC and grant Super Admin full permissions
DECLARE @AdmissionsModuleId bigint = (SELECT TOP 1 ModuleId FROM dbo.Modules WHERE ModuleName = N'Admissions');
DECLARE @EnquiryPageId bigint;
DECLARE @SuperAdminRoleId bigint = (SELECT TOP 1 RoleId FROM dbo.Roles WHERE RoleName = N'Super Admin' AND IsDeleted = 0);

IF @AdmissionsModuleId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Pages WHERE RoutePath = N'/enquiries')
    INSERT dbo.Pages(ModuleId, PageName, RoutePath, Icon, SortOrder)
    VALUES(@AdmissionsModuleId, N'Student Enquiry', N'/enquiries', N'message-square', 0);

SELECT @EnquiryPageId = PageId FROM dbo.Pages WHERE RoutePath = N'/enquiries';
IF @SuperAdminRoleId IS NOT NULL AND @EnquiryPageId IS NOT NULL
BEGIN
    INSERT dbo.RolePermissions(RoleId, PageId, PermissionId, IsGranted)
    SELECT @SuperAdminRoleId, @EnquiryPageId, pm.PermissionId, 1
    FROM dbo.Permissions pm
    WHERE pm.IsDeleted = 0
      AND NOT EXISTS (
          SELECT 1 FROM dbo.RolePermissions rp
          WHERE rp.RoleId = @SuperAdminRoleId AND rp.PageId = @EnquiryPageId AND rp.PermissionId = pm.PermissionId
      );
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Enquiry_GetAll
    @UserId bigint,
    @BranchId bigint = NULL,
    @Search nvarchar(150) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsSuperAdmin bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0 AND r.RoleName = N'Super Admin' AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    SET @Search = NULLIF(LTRIM(RTRIM(@Search)), N'');

    SELECT
        a.AdmissionId AS EnquiryId,
        a.BranchId,
        b.BranchName,
        a.CourseId,
        c.CourseName,
        c.CourseCode,
        a.ApplicantName AS StudentName,
        a.Phone AS MobileNumber,
        a.AlternativePhone AS AlternativeMobileNumber,
        a.Email,
        a.Address,
        a.Remarks,
        a.Status,
        a.CreatedAt
    FROM dbo.Admissions a
    JOIN dbo.Branches b ON b.BranchId = a.BranchId
    LEFT JOIN dbo.Courses c ON c.CourseId = a.CourseId
    WHERE a.IsDeleted = 0
      AND a.StudentId IS NULL
      AND (@IsSuperAdmin = 1 OR a.BranchId = @BranchId)
      AND (
          @Search IS NULL
          OR a.ApplicantName LIKE N'%' + @Search + N'%'
          OR a.Phone LIKE N'%' + @Search + N'%'
          OR a.AlternativePhone LIKE N'%' + @Search + N'%'
          OR a.Email LIKE N'%' + @Search + N'%'
          OR c.CourseName LIKE N'%' + @Search + N'%'
          OR a.Remarks LIKE N'%' + @Search + N'%'
      )
    ORDER BY a.CreatedAt DESC, a.AdmissionId DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Enquiry_Create
    @BranchId bigint = NULL,
    @CourseId bigint,
    @StudentName nvarchar(150),
    @MobileNumber nvarchar(30),
    @AlternativeMobileNumber nvarchar(30) = NULL,
    @Email nvarchar(255),
    @Address nvarchar(500),
    @Remarks nvarchar(1000),
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF @BranchId IS NULL
            SELECT TOP 1 @BranchId = BranchId FROM dbo.Branches WHERE IsActive = 1 AND IsDeleted = 0 ORDER BY BranchId;

        IF @BranchId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.Branches WHERE BranchId = @BranchId AND IsActive = 1 AND IsDeleted = 0)
            THROW 50040, 'A valid active branch is required.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Courses WHERE CourseId = @CourseId AND IsActive = 1 AND IsDeleted = 0
                       AND (BranchId = @BranchId OR BranchId IS NULL))
            THROW 50041, 'Selected course is unavailable.', 1;

        INSERT dbo.Admissions(
            BranchId, StudentId, CourseId, ApplicantName, Email, Phone,
            AlternativePhone, Address, Remarks, Status, CreatedBy, RegistrationFee
        )
        VALUES(
            @BranchId, NULL, @CourseId, @StudentName, @Email, @MobileNumber,
            @AlternativeMobileNumber, @Address, @Remarks, N'Enquiry', @ActorUserId, 0
        );
        DECLARE @EnquiryId bigint = SCOPE_IDENTITY();

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, BranchId, AfterJson)
        VALUES(@ActorUserId, N'Create', N'StudentEnquiry', CONVERT(nvarchar(100), @EnquiryId), @BranchId,
               (SELECT @EnquiryId AS EnquiryId, @StudentName AS StudentName, @CourseId AS CourseId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));

        COMMIT TRAN;
        SELECT @EnquiryId AS EnquiryId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Enquiry_Update
    @EnquiryId bigint,
    @CourseId bigint,
    @StudentName nvarchar(150),
    @MobileNumber nvarchar(30),
    @AlternativeMobileNumber nvarchar(30) = NULL,
    @Email nvarchar(255),
    @Address nvarchar(500),
    @Remarks nvarchar(1000),
    @Status nvarchar(30),
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM dbo.Admissions WHERE AdmissionId = @EnquiryId AND StudentId IS NULL AND IsDeleted = 0)
            THROW 50042, 'Enquiry record not found.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Courses WHERE CourseId = @CourseId AND IsActive = 1 AND IsDeleted = 0)
            THROW 50041, 'Selected course is unavailable.', 1;

        UPDATE dbo.Admissions
        SET CourseId = @CourseId,
            ApplicantName = @StudentName,
            Phone = @MobileNumber,
            AlternativePhone = @AlternativeMobileNumber,
            Email = @Email,
            Address = @Address,
            Remarks = @Remarks,
            Status = @Status,
            UpdatedAt = SYSDATETIME(),
            UpdatedBy = @ActorUserId
        WHERE AdmissionId = @EnquiryId;

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, AfterJson)
        VALUES(@ActorUserId, N'Update', N'StudentEnquiry', CONVERT(nvarchar(100), @EnquiryId),
               (SELECT @EnquiryId AS EnquiryId, @StudentName AS StudentName, @Status AS Status FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));

        COMMIT TRAN;
        SELECT CAST(1 AS bit) AS Succeeded;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Enquiry_Delete
    @EnquiryId bigint,
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Admissions
    SET IsDeleted = 1, UpdatedAt = SYSDATETIME(), UpdatedBy = @ActorUserId
    WHERE AdmissionId = @EnquiryId AND StudentId IS NULL AND IsDeleted = 0;

    SELECT CAST(CASE WHEN @@ROWCOUNT > 0 THEN 1 ELSE 0 END AS bit) AS Succeeded;
END;
GO
