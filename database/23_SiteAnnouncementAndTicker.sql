USE GyanodayaAcademy;
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.SiteAnnouncements', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.SiteAnnouncements
    (
        AnnouncementId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        OffersText nvarchar(500) NOT NULL,
        NotificationsText nvarchar(500) NOT NULL,
        DefaultMode nvarchar(20) NOT NULL CONSTRAINT DF_SiteAnnouncements_DefaultMode DEFAULT N'Offers',
        IsEnabled bit NOT NULL CONSTRAINT DF_SiteAnnouncements_IsEnabled DEFAULT 1,
        UpdatedBy bigint NULL CONSTRAINT FK_SiteAnnouncements_UpdatedBy REFERENCES dbo.Users(UserId),
        UpdatedAt datetime2 NOT NULL CONSTRAINT DF_SiteAnnouncements_UpdatedAt DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.SiteAnnouncements)
BEGIN
    INSERT dbo.SiteAnnouncements(OffersText, NotificationsText, DefaultMode, IsEnabled)
    VALUES(
        N'Early-Bird Scholarship & Special Fee Discounts on ADCA, DCA & PGDCA Admissions — Enroll Today!',
        N'ADCA, DCA & NIELIT O Level New Batches Starting Soon • Online Certificate Verification Live!',
        N'Offers',
        1
    );
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_SiteAnnouncement_Get
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1
        AnnouncementId,
        OffersText,
        NotificationsText,
        DefaultMode,
        IsEnabled,
        UpdatedAt
    FROM dbo.SiteAnnouncements
    ORDER BY AnnouncementId DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_SiteAnnouncement_Upsert
    @OffersText nvarchar(500),
    @NotificationsText nvarchar(500),
    @DefaultMode nvarchar(20) = N'Offers',
    @IsEnabled bit = 1,
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @OffersText = COALESCE(NULLIF(LTRIM(RTRIM(@OffersText)), N''), N'No active offers at the moment.');
    SET @NotificationsText = COALESCE(NULLIF(LTRIM(RTRIM(@NotificationsText)), N''), N'No new notifications at the moment.');
    SET @DefaultMode = CASE WHEN @DefaultMode = N'Notifications' THEN N'Notifications' ELSE N'Offers' END;

    BEGIN TRY
        BEGIN TRAN;

        DECLARE @Id bigint = (SELECT TOP 1 AnnouncementId FROM dbo.SiteAnnouncements ORDER BY AnnouncementId DESC);
        IF @Id IS NULL
        BEGIN
            INSERT dbo.SiteAnnouncements(OffersText, NotificationsText, DefaultMode, IsEnabled, UpdatedBy)
            VALUES(@OffersText, @NotificationsText, @DefaultMode, @IsEnabled, @ActorUserId);
            SET @Id = SCOPE_IDENTITY();
        END
        ELSE
        BEGIN
            UPDATE dbo.SiteAnnouncements
            SET OffersText = @OffersText,
                NotificationsText = @NotificationsText,
                DefaultMode = @DefaultMode,
                IsEnabled = @IsEnabled,
                UpdatedBy = @ActorUserId,
                UpdatedAt = SYSUTCDATETIME()
            WHERE AnnouncementId = @Id;
        END;

        INSERT dbo.AuditLogs(UserId, Action, EntityName, EntityId, AfterJson)
        VALUES(@ActorUserId, N'Update', N'SiteAnnouncement', CONVERT(nvarchar(100), @Id),
               (SELECT @Id AS AnnouncementId, @OffersText AS OffersText, @NotificationsText AS NotificationsText,
                       @DefaultMode AS DefaultMode, @IsEnabled AS IsEnabled FOR JSON PATH, WITHOUT_ARRAY_WRAPPER));

        COMMIT TRAN;

        SELECT @Id AS AnnouncementId, @OffersText AS OffersText, @NotificationsText AS NotificationsText,
               @DefaultMode AS DefaultMode, @IsEnabled AS IsEnabled, SYSUTCDATETIME() AS UpdatedAt;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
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

    SELECT TOP 1
        AnnouncementId,
        OffersText,
        NotificationsText,
        DefaultMode,
        IsEnabled,
        UpdatedAt
    FROM dbo.SiteAnnouncements
    ORDER BY AnnouncementId DESC;
END;
GO
