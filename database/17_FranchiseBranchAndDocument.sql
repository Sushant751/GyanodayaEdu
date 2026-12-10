USE GyanodayaAcademy;
GO

-- 1. Add documentation storage columns to dbo.Franchises if missing
IF COL_LENGTH('dbo.Franchises', 'DocumentFileName') IS NULL
    ALTER TABLE dbo.Franchises ADD DocumentFileName nvarchar(255) NULL;
GO
IF COL_LENGTH('dbo.Franchises', 'DocumentContentType') IS NULL
    ALTER TABLE dbo.Franchises ADD DocumentContentType nvarchar(100) NULL;
GO
IF COL_LENGTH('dbo.Franchises', 'DocumentData') IS NULL
    ALTER TABLE dbo.Franchises ADD DocumentData varbinary(max) NULL;
GO

-- 2. Atomic procedure to create Franchise + New Branch + Owner User + Assigned Roles
CREATE OR ALTER PROCEDURE dbo.sp_Franchise_CreateWithBranchAndOwner
    @FullName nvarchar(150),
    @UserName nvarchar(100),
    @Email nvarchar(255) = NULL,
    @PasswordHash nvarchar(500),
    @IsActive bit = 1,
    @RoleIdsJson nvarchar(max) = N'[]',
    @BranchName nvarchar(150),
    @BranchCode nvarchar(30),
    @BranchAddress nvarchar(500) = NULL,
    @BranchCity nvarchar(100) = NULL,
    @BranchPhone nvarchar(30) = NULL,
    @BranchEmail nvarchar(255) = NULL,
    @DocumentFileName nvarchar(255),
    @DocumentContentType nvarchar(100),
    @DocumentData varbinary(max),
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRAN;

        IF EXISTS (SELECT 1 FROM dbo.Users WHERE UserName = @UserName AND IsDeleted = 0)
            THROW 50006, 'A user with this username already exists.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Branches WHERE BranchCode = @BranchCode AND IsDeleted = 0)
           OR EXISTS (SELECT 1 FROM dbo.Franchises WHERE FranchiseCode = @BranchCode AND IsDeleted = 0)
            THROW 50025, 'A branch / franchise with this code already exists.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Branches WHERE BranchName = @BranchName AND IsDeleted = 0)
            THROW 50026, 'A branch with this name already exists.', 1;

        INSERT dbo.Franchises(
            FranchiseName, FranchiseCode, OwnerUserId, IsActive,
            DocumentFileName, DocumentContentType, DocumentData, CreatedBy)
        VALUES(
            @BranchName, @BranchCode, NULL, @IsActive,
            @DocumentFileName, @DocumentContentType, @DocumentData, @ActorUserId);
        DECLARE @NewFranchiseId bigint = SCOPE_IDENTITY();

        INSERT dbo.Branches(
            FranchiseId, BranchName, BranchCode, Address, City, Phone, Email, IsActive, CreatedBy)
        VALUES(
            @NewFranchiseId, @BranchName, @BranchCode, @BranchAddress, @BranchCity, @BranchPhone, @BranchEmail, @IsActive, @ActorUserId);
        DECLARE @NewBranchId bigint = SCOPE_IDENTITY();

        INSERT dbo.Users(BranchId, FullName, Email, UserName, PasswordHash, IsActive, CreatedBy)
        VALUES(@NewBranchId, @FullName, @Email, @UserName, @PasswordHash, @IsActive, @ActorUserId);
        DECLARE @NewUserId bigint = SCOPE_IDENTITY();

        UPDATE dbo.Franchises
        SET OwnerUserId = @NewUserId,
            UpdatedAt = SYSDATETIME(),
            UpdatedBy = @ActorUserId
        WHERE FranchiseId = @NewFranchiseId;

        INSERT dbo.UserRoles(UserId, RoleId, BranchId, IsDeleted, CreatedBy)
        SELECT DISTINCT @NewUserId, r.RoleId, NULL, 0, @ActorUserId
        FROM OPENJSON(@RoleIdsJson) WITH (RoleId bigint '$') j
        JOIN dbo.Roles r ON r.RoleId = j.RoleId AND r.IsDeleted = 0;

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, BranchId, AfterJson)
        VALUES(
            @ActorUserId, N'Create', N'FranchiseBranchUser', CONVERT(nvarchar(100), @NewUserId), @NewBranchId,
            (SELECT @NewUserId AS UserId, @UserName AS UserName, @NewBranchId AS BranchId, @NewFranchiseId AS FranchiseId,
                    @BranchName AS BranchName, @BranchCode AS BranchCode, @DocumentFileName AS DocumentFileName
             FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));

        COMMIT TRAN;

        SELECT @NewUserId AS UserId, @NewBranchId AS BranchId, @NewFranchiseId AS FranchiseId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

-- 3. Update sp_User_GetAllForRbac to include Franchise document indicator and BranchCode
CREATE OR ALTER PROCEDURE dbo.sp_User_GetAllForRbac
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        u.UserId,
        u.FullName,
        u.UserName,
        u.Email,
        u.BranchId,
        b.BranchName,
        b.BranchCode,
        f.FranchiseId,
        f.DocumentFileName AS FranchiseDocumentName,
        CAST(CASE WHEN f.DocumentData IS NOT NULL THEN 1 ELSE 0 END AS bit) AS HasFranchiseDocument,
        u.IsActive,
        CAST(CASE WHEN u.IsLocked = 1 AND (u.LockoutEnd IS NULL OR u.LockoutEnd > SYSUTCDATETIME()) THEN 1 ELSE 0 END AS bit) AS IsLocked,
        COALESCE((
            SELECT STRING_AGG(CONVERT(nvarchar(20), ur.RoleId), N',')
            FROM dbo.UserRoles ur
            JOIN dbo.Roles r ON r.RoleId = ur.RoleId AND r.IsDeleted = 0
            WHERE ur.UserId = u.UserId AND ur.IsDeleted = 0
        ), N'') AS RoleIdsCsv,
        COALESCE((
            SELECT STRING_AGG(r.RoleName, N', ')
            FROM dbo.UserRoles ur
            JOIN dbo.Roles r ON r.RoleId = ur.RoleId AND r.IsDeleted = 0
            WHERE ur.UserId = u.UserId AND ur.IsDeleted = 0
        ), N'') AS RoleNamesCsv
    FROM dbo.Users u
    LEFT JOIN dbo.Branches b ON b.BranchId = u.BranchId AND b.IsDeleted = 0
    LEFT JOIN dbo.Franchises f ON f.FranchiseId = b.FranchiseId AND f.IsDeleted = 0
    WHERE u.IsDeleted = 0
    ORDER BY u.UserId;
END;
GO

-- 4. Retrieve combined franchise PDF document by BranchId
CREATE OR ALTER PROCEDURE dbo.sp_Franchise_GetDocumentByBranchId
    @BranchId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1
        f.FranchiseId,
        f.FranchiseName,
        f.FranchiseCode,
        f.OwnerUserId,
        b.BranchId,
        f.DocumentFileName,
        f.DocumentContentType,
        f.DocumentData
    FROM dbo.Branches b
    JOIN dbo.Franchises f ON f.FranchiseId = b.FranchiseId AND f.IsDeleted = 0
    WHERE b.BranchId = @BranchId
      AND b.IsDeleted = 0
      AND f.DocumentData IS NOT NULL;
END;
GO
