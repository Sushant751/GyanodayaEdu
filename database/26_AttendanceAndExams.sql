USE GyanodayaAcademy;
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================================
-- 1. RBAC PAGES & PERMISSIONS FOR ATTENDANCE AND EXAMS
-- ============================================================================
DECLARE @AcademicModuleId bigint = (SELECT TOP 1 ModuleId FROM dbo.Modules WHERE ModuleName = N'Academic' AND IsDeleted = 0);
IF @AcademicModuleId IS NULL
    SET @AcademicModuleId = (SELECT TOP 1 ModuleId FROM dbo.Modules WHERE IsDeleted = 0 ORDER BY ModuleId);

-- Re-enable Attendance page
IF EXISTS (SELECT 1 FROM dbo.Pages WHERE RoutePath = N'/attendance' AND IsDeleted = 0)
BEGIN
    UPDATE dbo.Pages
    SET PageName = N'Attendance', SortOrder = 5, IsActive = 1, UpdatedAt = SYSDATETIME()
    WHERE RoutePath = N'/attendance' AND IsDeleted = 0;
END
ELSE
BEGIN
    INSERT dbo.Pages (ModuleId, PageName, RoutePath, SortOrder, IsActive)
    VALUES (@AcademicModuleId, N'Attendance', N'/attendance', 5, 1);
END;

-- Add Exams page
IF EXISTS (SELECT 1 FROM dbo.Pages WHERE RoutePath = N'/exams' AND IsDeleted = 0)
BEGIN
    UPDATE dbo.Pages
    SET PageName = N'Exams', SortOrder = 6, IsActive = 1, UpdatedAt = SYSDATETIME()
    WHERE RoutePath = N'/exams' AND IsDeleted = 0;
END
ELSE
BEGIN
    INSERT dbo.Pages (ModuleId, PageName, RoutePath, SortOrder, IsActive)
    VALUES (@AcademicModuleId, N'Exams', N'/exams', 6, 1);
END;

UPDATE dbo.Pages SET SortOrder = 7 WHERE RoutePath = N'/masters' AND IsDeleted = 0;
UPDATE dbo.Pages SET SortOrder = 8 WHERE RoutePath = N'/admin/roles' AND IsDeleted = 0;

-- Grant View, Add, Edit, Delete on /attendance and /exams to Super Admin, Admin, Franchise Owner, and Teacher (View/Add/Edit)
INSERT dbo.RolePermissions (RoleId, PageId, PermissionId, IsGranted)
SELECT r.RoleId, p.PageId, perm.PermissionId, 1
FROM dbo.Roles r
CROSS JOIN dbo.Pages p
CROSS JOIN dbo.Permissions perm
WHERE r.IsDeleted = 0
  AND p.IsDeleted = 0
  AND perm.IsDeleted = 0
  AND p.RoutePath IN (N'/attendance', N'/exams')
  AND (
      (r.RoleName IN (N'Super Admin', N'Admin', N'Franchise Owner') AND perm.PermissionName IN (N'View', N'Add', N'Edit', N'Delete'))
      OR (r.RoleName = N'Teacher' AND perm.PermissionName IN (N'View', N'Add', N'Edit'))
  )
  AND NOT EXISTS (
      SELECT 1 FROM dbo.RolePermissions rp
      WHERE rp.RoleId = r.RoleId AND rp.PageId = p.PageId AND rp.PermissionId = perm.PermissionId
  );

UPDATE rp
SET rp.IsGranted = 1, rp.UpdatedAt = SYSDATETIME()
FROM dbo.RolePermissions rp
JOIN dbo.Roles r ON r.RoleId = rp.RoleId
JOIN dbo.Pages p ON p.PageId = rp.PageId
JOIN dbo.Permissions perm ON perm.PermissionId = rp.PermissionId
WHERE p.RoutePath IN (N'/attendance', N'/exams')
  AND (
      (r.RoleName IN (N'Super Admin', N'Admin', N'Franchise Owner') AND perm.PermissionName IN (N'View', N'Add', N'Edit', N'Delete'))
      OR (r.RoleName = N'Teacher' AND perm.PermissionName IN (N'View', N'Add', N'Edit'))
  );
GO

-- Update Role Management page ordering so Attendance and Exams appear neatly
CREATE OR ALTER PROCEDURE dbo.sp_Rbac_GetPagesAndPermissions
AS
BEGIN
    SET NOCOUNT ON;
    SELECT p.PageId, m.ModuleName, p.PageName, p.RoutePath
    FROM dbo.Pages p
    JOIN dbo.Modules m ON m.ModuleId = p.ModuleId
    WHERE p.IsActive = 1 AND p.IsDeleted = 0
      AND m.IsActive = 1 AND m.IsDeleted = 0
    ORDER BY
        CASE p.RoutePath
            WHEN N'/dashboard' THEN 1
            WHEN N'/enquiries' THEN 2
            WHEN N'/enquiries/view' THEN 3
            WHEN N'/registration' THEN 4
            WHEN N'/students' THEN 5
            WHEN N'/attendance' THEN 6
            WHEN N'/exams' THEN 7
            WHEN N'/masters' THEN 8
            WHEN N'/admin/roles' THEN 9
            ELSE 99
        END,
        m.SortOrder, p.SortOrder, p.PageId;

    SELECT PermissionId, PermissionName
    FROM dbo.Permissions
    WHERE IsDeleted = 0
      AND PermissionName IN (N'View', N'Add', N'Edit', N'Delete')
    ORDER BY
        CASE PermissionName
            WHEN N'View' THEN 1
            WHEN N'Add' THEN 2
            WHEN N'Edit' THEN 3
            WHEN N'Delete' THEN 4
            ELSE 99
        END;

    SELECT BranchId, BranchName, BranchCode
    FROM dbo.Branches
    WHERE IsActive = 1 AND IsDeleted = 0
    ORDER BY BranchName;
END;
GO

-- ============================================================================
-- 2. STUDENT ATTENDANCE TABLE & STORED PROCEDURES
-- ============================================================================
IF OBJECT_ID('dbo.StudentAttendance', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.StudentAttendance (
        AttendanceId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        BranchId bigint NOT NULL,
        BatchId bigint NULL,
        StudentId bigint NOT NULL,
        AttendanceDate date NOT NULL,
        Status nvarchar(20) NOT NULL,
        Remarks nvarchar(250) NULL,
        MarkedBy bigint NOT NULL,
        CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_StudentAttendance_CreatedAt DEFAULT (SYSDATETIME()),
        UpdatedAt datetime2(3) NULL,
        UpdatedBy bigint NULL,
        CONSTRAINT FK_StudentAttendance_Branches FOREIGN KEY (BranchId) REFERENCES dbo.Branches(BranchId),
        CONSTRAINT FK_StudentAttendance_Batches FOREIGN KEY (BatchId) REFERENCES dbo.Batches(BatchId),
        CONSTRAINT FK_StudentAttendance_Students FOREIGN KEY (StudentId) REFERENCES dbo.Students(StudentId),
        CONSTRAINT UQ_StudentAttendance_Student_Date UNIQUE (StudentId, AttendanceDate),
        CONSTRAINT CK_StudentAttendance_Status CHECK (Status IN (N'Present', N'Absent', N'Late', N'Leave'))
    );
    CREATE INDEX IX_StudentAttendance_Branch_Date ON dbo.StudentAttendance(BranchId, AttendanceDate);
    CREATE INDEX IX_StudentAttendance_Batch_Date ON dbo.StudentAttendance(BatchId, AttendanceDate);
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Attendance_GetOptions
    @UserId bigint,
    @BranchId bigint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsGlobal bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0
          AND r.RoleName IN (N'Super Admin', N'Admin')
          AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    SELECT BranchId, BranchName, BranchCode
    FROM dbo.Branches
    WHERE IsActive = 1 AND IsDeleted = 0
      AND (@IsGlobal = 1 OR BranchId = @BranchId)
    ORDER BY BranchName;

    SELECT b.BatchId, b.BranchId, b.CourseId, b.BatchName, c.CourseName, c.CourseCode
    FROM dbo.Batches b
    LEFT JOIN dbo.Courses c ON c.CourseId = b.CourseId
    WHERE b.IsActive = 1 AND b.IsDeleted = 0
      AND (@IsGlobal = 1 OR b.BranchId = @BranchId OR b.BranchId IS NULL)
    ORDER BY b.BatchName;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Attendance_GetSheet
    @UserId bigint,
    @ActorBranchId bigint = NULL,
    @FilterBranchId bigint = NULL,
    @FilterBatchId bigint = NULL,
    @AttendanceDate date,
    @Search nvarchar(150) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsGlobal bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0
          AND r.RoleName IN (N'Super Admin', N'Admin')
          AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    DECLARE @EffectiveBranchId bigint = CASE WHEN @IsGlobal = 1 THEN @FilterBranchId ELSE @ActorBranchId END;
    SET @Search = NULLIF(LTRIM(RTRIM(@Search)), N'');

    SELECT
        s.StudentId,
        s.AdmissionNumber,
        s.RegistrationNumber,
        s.FullName,
        s.Phone,
        s.BranchId,
        br.BranchName,
        s.CourseId,
        c.CourseName,
        c.CourseCode,
        s.BatchId,
        bt.BatchName,
        a.AttendanceId,
        a.Status,
        a.Remarks,
        a.UpdatedAt,
        a.CreatedAt AS MarkedAt,
        ISNULL(st.TotalDays, 0) AS TotalDays,
        ISNULL(st.PresentDays, 0) AS PresentDays,
        ISNULL(st.AbsentDays, 0) AS AbsentDays,
        ISNULL(st.LateDays, 0) AS LateDays,
        ISNULL(st.LeaveDays, 0) AS LeaveDays
    FROM dbo.Students s
    JOIN dbo.Branches br ON br.BranchId = s.BranchId
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    LEFT JOIN dbo.Batches bt ON bt.BatchId = s.BatchId
    LEFT JOIN dbo.StudentAttendance a ON a.StudentId = s.StudentId AND a.AttendanceDate = @AttendanceDate
    OUTER APPLY (
        SELECT
            COUNT(*) AS TotalDays,
            SUM(CASE WHEN sa.Status = N'Present' THEN 1 ELSE 0 END) AS PresentDays,
            SUM(CASE WHEN sa.Status = N'Absent' THEN 1 ELSE 0 END) AS AbsentDays,
            SUM(CASE WHEN sa.Status = N'Late' THEN 1 ELSE 0 END) AS LateDays,
            SUM(CASE WHEN sa.Status = N'Leave' THEN 1 ELSE 0 END) AS LeaveDays
        FROM dbo.StudentAttendance sa
        WHERE sa.StudentId = s.StudentId
    ) st
    WHERE s.IsDeleted = 0
      AND s.IsActive = 1
      AND (@EffectiveBranchId IS NULL OR s.BranchId = @EffectiveBranchId)
      AND (@FilterBatchId IS NULL OR (@FilterBatchId = -1 AND s.BatchId IS NULL) OR s.BatchId = @FilterBatchId)
      AND (
          @Search IS NULL
          OR s.FullName LIKE N'%' + @Search + N'%'
          OR s.AdmissionNumber LIKE N'%' + @Search + N'%'
          OR s.RegistrationNumber LIKE N'%' + @Search + N'%'
          OR s.Phone LIKE N'%' + @Search + N'%'
      )
    ORDER BY br.BranchName, bt.BatchName, s.FullName;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Attendance_UpsertEntry
    @UserId bigint,
    @ActorBranchId bigint = NULL,
    @StudentId bigint,
    @AttendanceDate date,
    @Status nvarchar(20),
    @Remarks nvarchar(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @Status NOT IN (N'Present', N'Absent', N'Late', N'Leave')
        THROW 50040, 'Invalid attendance status. Use Present, Absent, Late, or Leave.', 1;

    DECLARE @IsGlobal bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0
          AND r.RoleName IN (N'Super Admin', N'Admin')
          AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    DECLARE @StudentBranchId bigint, @StudentBatchId bigint;
    SELECT TOP 1 @StudentBranchId = s.BranchId, @StudentBatchId = s.BatchId
    FROM dbo.Students s
    WHERE s.StudentId = @StudentId AND s.IsDeleted = 0;

    IF @StudentBranchId IS NULL
        THROW 50041, 'Student not found.', 1;
    IF @IsGlobal = 0 AND (@ActorBranchId IS NULL OR @StudentBranchId <> @ActorBranchId)
        THROW 50042, 'You can only mark attendance for students in your branch.', 1;

    SET @Remarks = NULLIF(LTRIM(RTRIM(@Remarks)), N'');

    IF EXISTS (SELECT 1 FROM dbo.StudentAttendance WHERE StudentId = @StudentId AND AttendanceDate = @AttendanceDate)
    BEGIN
        UPDATE dbo.StudentAttendance
        SET Status = @Status,
            Remarks = @Remarks,
            BatchId = @StudentBatchId,
            BranchId = @StudentBranchId,
            UpdatedAt = SYSDATETIME(),
            UpdatedBy = @UserId
        WHERE StudentId = @StudentId AND AttendanceDate = @AttendanceDate;
    END
    ELSE
    BEGIN
        INSERT dbo.StudentAttendance (BranchId, BatchId, StudentId, AttendanceDate, Status, Remarks, MarkedBy)
        VALUES (@StudentBranchId, @StudentBatchId, @StudentId, @AttendanceDate, @Status, @Remarks, @UserId);
    END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Attendance_GetSummaryReport
    @UserId bigint,
    @ActorBranchId bigint = NULL,
    @FilterBranchId bigint = NULL,
    @FilterBatchId bigint = NULL,
    @FromDate date,
    @ToDate date,
    @Search nvarchar(150) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsGlobal bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0
          AND r.RoleName IN (N'Super Admin', N'Admin')
          AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    DECLARE @EffectiveBranchId bigint = CASE WHEN @IsGlobal = 1 THEN @FilterBranchId ELSE @ActorBranchId END;
    SET @Search = NULLIF(LTRIM(RTRIM(@Search)), N'');

    SELECT
        s.StudentId,
        s.AdmissionNumber,
        s.RegistrationNumber,
        s.FullName,
        br.BranchName,
        c.CourseName,
        c.CourseCode,
        bt.BatchName,
        COUNT(a.AttendanceId) AS TotalMarked,
        SUM(CASE WHEN a.Status = N'Present' THEN 1 ELSE 0 END) AS PresentDays,
        SUM(CASE WHEN a.Status = N'Absent' THEN 1 ELSE 0 END) AS AbsentDays,
        SUM(CASE WHEN a.Status = N'Late' THEN 1 ELSE 0 END) AS LateDays,
        SUM(CASE WHEN a.Status = N'Leave' THEN 1 ELSE 0 END) AS LeaveDays,
        CAST(CASE
            WHEN COUNT(a.AttendanceId) > 0
                THEN ROUND((SUM(CASE WHEN a.Status IN (N'Present', N'Late') THEN 1.0 ELSE 0.0 END) * 100.0) / COUNT(a.AttendanceId), 1)
            ELSE 0.0
        END AS decimal(5,1)) AS AttendancePercent
    FROM dbo.Students s
    JOIN dbo.Branches br ON br.BranchId = s.BranchId
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    LEFT JOIN dbo.Batches bt ON bt.BatchId = s.BatchId
    LEFT JOIN dbo.StudentAttendance a
        ON a.StudentId = s.StudentId
       AND a.AttendanceDate BETWEEN @FromDate AND @ToDate
    WHERE s.IsDeleted = 0
      AND (@EffectiveBranchId IS NULL OR s.BranchId = @EffectiveBranchId)
      AND (@FilterBatchId IS NULL OR (@FilterBatchId = -1 AND s.BatchId IS NULL) OR s.BatchId = @FilterBatchId)
      AND (
          @Search IS NULL
          OR s.FullName LIKE N'%' + @Search + N'%'
          OR s.AdmissionNumber LIKE N'%' + @Search + N'%'
          OR s.RegistrationNumber LIKE N'%' + @Search + N'%'
      )
    GROUP BY s.StudentId, s.AdmissionNumber, s.RegistrationNumber, s.FullName, br.BranchName, c.CourseName, c.CourseCode, bt.BatchName
    ORDER BY br.BranchName, s.FullName;
END;
GO

-- ============================================================================
-- 3. EXAMS, MCQ QUESTIONS, ATTEMPTS & STUDENT AUTH PROCEDURES
-- ============================================================================
IF OBJECT_ID('dbo.Exams', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Exams (
        ExamId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        Title nvarchar(200) NOT NULL,
        Description nvarchar(1000) NULL,
        CourseId bigint NULL,
        BranchId bigint NULL,
        DurationMinutes int NOT NULL CONSTRAINT DF_Exams_DurationMinutes DEFAULT (30),
        PassPercentage decimal(5,2) NOT NULL CONSTRAINT DF_Exams_PassPercentage DEFAULT (40.00),
        IsPublished bit NOT NULL CONSTRAINT DF_Exams_IsPublished DEFAULT (0),
        IsDeleted bit NOT NULL CONSTRAINT DF_Exams_IsDeleted DEFAULT (0),
        CreatedBy bigint NOT NULL,
        CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_Exams_CreatedAt DEFAULT (SYSDATETIME()),
        UpdatedAt datetime2(3) NULL,
        UpdatedBy bigint NULL,
        CONSTRAINT FK_Exams_Courses FOREIGN KEY (CourseId) REFERENCES dbo.Courses(CourseId),
        CONSTRAINT FK_Exams_Branches FOREIGN KEY (BranchId) REFERENCES dbo.Branches(BranchId)
    );
END;
GO

IF OBJECT_ID('dbo.ExamQuestions', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.ExamQuestions (
        QuestionId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        ExamId bigint NOT NULL,
        QuestionText nvarchar(1500) NOT NULL,
        OptionA nvarchar(500) NOT NULL,
        OptionB nvarchar(500) NOT NULL,
        OptionC nvarchar(500) NOT NULL,
        OptionD nvarchar(500) NOT NULL,
        CorrectOption nchar(1) NOT NULL,
        Marks int NOT NULL CONSTRAINT DF_ExamQuestions_Marks DEFAULT (1),
        SortOrder int NOT NULL CONSTRAINT DF_ExamQuestions_SortOrder DEFAULT (1),
        IsDeleted bit NOT NULL CONSTRAINT DF_ExamQuestions_IsDeleted DEFAULT (0),
        CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_ExamQuestions_CreatedAt DEFAULT (SYSDATETIME()),
        CONSTRAINT FK_ExamQuestions_Exams FOREIGN KEY (ExamId) REFERENCES dbo.Exams(ExamId),
        CONSTRAINT CK_ExamQuestions_CorrectOption CHECK (CorrectOption IN (N'A', N'B', N'C', N'D'))
    );
    CREATE INDEX IX_ExamQuestions_Exam ON dbo.ExamQuestions(ExamId, SortOrder);
END;
GO

IF OBJECT_ID('dbo.StudentExamAttempts', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.StudentExamAttempts (
        AttemptId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        ExamId bigint NOT NULL,
        StudentId bigint NOT NULL,
        BranchId bigint NOT NULL,
        Status nvarchar(20) NOT NULL,
        TotalQuestions int NOT NULL CONSTRAINT DF_StudentExamAttempts_TotalQ DEFAULT (0),
        CorrectAnswers int NOT NULL CONSTRAINT DF_StudentExamAttempts_Correct DEFAULT (0),
        TotalMarks int NOT NULL CONSTRAINT DF_StudentExamAttempts_TotalMarks DEFAULT (0),
        ObtainedMarks int NOT NULL CONSTRAINT DF_StudentExamAttempts_ObtainedMarks DEFAULT (0),
        Percentage decimal(5,2) NOT NULL CONSTRAINT DF_StudentExamAttempts_Pct DEFAULT (0),
        Passed bit NOT NULL CONSTRAINT DF_StudentExamAttempts_Passed DEFAULT (0),
        StartedAt datetime2(3) NOT NULL CONSTRAINT DF_StudentExamAttempts_Started DEFAULT (SYSDATETIME()),
        SubmittedAt datetime2(3) NULL,
        CONSTRAINT FK_StudentExamAttempts_Exams FOREIGN KEY (ExamId) REFERENCES dbo.Exams(ExamId),
        CONSTRAINT FK_StudentExamAttempts_Students FOREIGN KEY (StudentId) REFERENCES dbo.Students(StudentId),
        CONSTRAINT FK_StudentExamAttempts_Branches FOREIGN KEY (BranchId) REFERENCES dbo.Branches(BranchId)
    );
    CREATE INDEX IX_StudentExamAttempts_Exam_Student ON dbo.StudentExamAttempts(ExamId, StudentId);
END;
GO

IF OBJECT_ID('dbo.StudentExamAnswers', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.StudentExamAnswers (
        AnswerId bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        AttemptId bigint NOT NULL,
        QuestionId bigint NOT NULL,
        SelectedOption nchar(1) NULL,
        IsCorrect bit NOT NULL CONSTRAINT DF_StudentExamAnswers_IsCorrect DEFAULT (0),
        MarksAwarded int NOT NULL CONSTRAINT DF_StudentExamAnswers_Marks DEFAULT (0),
        CONSTRAINT FK_StudentExamAnswers_Attempts FOREIGN KEY (AttemptId) REFERENCES dbo.StudentExamAttempts(AttemptId),
        CONSTRAINT FK_StudentExamAnswers_Questions FOREIGN KEY (QuestionId) REFERENCES dbo.ExamQuestions(QuestionId),
        CONSTRAINT UQ_StudentExamAnswers_Attempt_Question UNIQUE (AttemptId, QuestionId)
    );
END;
GO

-- Student login lookup by AdmissionNumber, RegistrationNumber, Email, or Phone
CREATE OR ALTER PROCEDURE dbo.sp_Student_GetForLogin
    @Identifier nvarchar(255)
AS
BEGIN
    SET NOCOUNT ON;
    SET @Identifier = LTRIM(RTRIM(@Identifier));

    SELECT TOP 1
        s.StudentId,
        s.BranchId,
        b.BranchName,
        s.CourseId,
        c.CourseName,
        c.CourseCode,
        s.AdmissionNumber,
        s.RegistrationNumber,
        s.FullName,
        s.Email,
        s.Phone,
        s.PasswordHash,
        s.IsActive,
        s.IsDeleted
    FROM dbo.Students s
    JOIN dbo.Branches b ON b.BranchId = s.BranchId
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    WHERE s.IsDeleted = 0
      AND (
          s.AdmissionNumber = @Identifier
          OR s.RegistrationNumber = @Identifier
          OR s.Email = @Identifier
          OR s.Phone = @Identifier
      )
    ORDER BY s.StudentId DESC;
END;
GO

-- Allow Admin / Staff to set or reset a student's exam portal password
CREATE OR ALTER PROCEDURE dbo.sp_Student_SetPassword
    @StudentId bigint,
    @PasswordHash nvarchar(500),
    @ActorUserId bigint,
    @ActorBranchId bigint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsGlobal bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @ActorUserId AND ur.IsDeleted = 0
          AND r.RoleName IN (N'Super Admin', N'Admin')
          AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    DECLARE @StudentBranchId bigint = (SELECT TOP 1 BranchId FROM dbo.Students WHERE StudentId = @StudentId AND IsDeleted = 0);
    IF @StudentBranchId IS NULL
        THROW 50043, 'Student not found.', 1;
    IF @IsGlobal = 0 AND (@ActorBranchId IS NULL OR @StudentBranchId <> @ActorBranchId)
        THROW 50044, 'You can only update passwords for students in your branch.', 1;

    UPDATE dbo.Students
    SET PasswordHash = @PasswordHash,
        UpdatedAt = SYSDATETIME(),
        UpdatedBy = @ActorUserId
    WHERE StudentId = @StudentId;
END;
GO

-- Admin: List exams
CREATE OR ALTER PROCEDURE dbo.sp_Exam_GetAll
    @UserId bigint,
    @ActorBranchId bigint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsGlobal bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0
          AND r.RoleName IN (N'Super Admin', N'Admin')
          AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    SELECT
        e.ExamId,
        e.Title,
        e.Description,
        e.CourseId,
        c.CourseName,
        c.CourseCode,
        e.BranchId,
        b.BranchName,
        e.DurationMinutes,
        e.PassPercentage,
        e.IsPublished,
        e.CreatedAt,
        ISNULL(q.QuestionCount, 0) AS QuestionCount,
        ISNULL(q.TotalMarks, 0) AS TotalMarks,
        ISNULL(atp.AttemptCount, 0) AS AttemptCount,
        ISNULL(atp.PassedCount, 0) AS PassedCount
    FROM dbo.Exams e
    LEFT JOIN dbo.Courses c ON c.CourseId = e.CourseId
    LEFT JOIN dbo.Branches b ON b.BranchId = e.BranchId
    OUTER APPLY (
        SELECT COUNT(*) AS QuestionCount, ISNULL(SUM(Marks), 0) AS TotalMarks
        FROM dbo.ExamQuestions eq
        WHERE eq.ExamId = e.ExamId AND eq.IsDeleted = 0
    ) q
    OUTER APPLY (
        SELECT COUNT(*) AS AttemptCount,
               SUM(CASE WHEN a.Status = N'Completed' AND a.Passed = 1 THEN 1 ELSE 0 END) AS PassedCount
        FROM dbo.StudentExamAttempts a
        WHERE a.ExamId = e.ExamId
    ) atp
    WHERE e.IsDeleted = 0
      AND (@IsGlobal = 1 OR e.BranchId IS NULL OR e.BranchId = @ActorBranchId)
    ORDER BY e.CreatedAt DESC, e.ExamId DESC;
END;
GO

-- Admin: Create or Update exam
CREATE OR ALTER PROCEDURE dbo.sp_Exam_Save
    @ExamId bigint = NULL,
    @Title nvarchar(200),
    @Description nvarchar(1000) = NULL,
    @CourseId bigint = NULL,
    @BranchId bigint = NULL,
    @DurationMinutes int = 30,
    @PassPercentage decimal(5,2) = 40.00,
    @IsPublished bit = 0,
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    IF @DurationMinutes < 1 SET @DurationMinutes = 30;
    IF @PassPercentage < 0 OR @PassPercentage > 100 SET @PassPercentage = 40;

    IF @ExamId IS NULL OR @ExamId <= 0
    BEGIN
        INSERT dbo.Exams (Title, Description, CourseId, BranchId, DurationMinutes, PassPercentage, IsPublished, CreatedBy)
        VALUES (LTRIM(RTRIM(@Title)), NULLIF(LTRIM(RTRIM(@Description)), N''), @CourseId, @BranchId, @DurationMinutes, @PassPercentage, @IsPublished, @ActorUserId);
        SELECT CAST(SCOPE_IDENTITY() AS bigint) AS ExamId;
    END
    ELSE
    BEGIN
        UPDATE dbo.Exams
        SET Title = LTRIM(RTRIM(@Title)),
            Description = NULLIF(LTRIM(RTRIM(@Description)), N''),
            CourseId = @CourseId,
            BranchId = @BranchId,
            DurationMinutes = @DurationMinutes,
            PassPercentage = @PassPercentage,
            IsPublished = @IsPublished,
            UpdatedAt = SYSDATETIME(),
            UpdatedBy = @ActorUserId
        WHERE ExamId = @ExamId AND IsDeleted = 0;
        SELECT @ExamId AS ExamId;
    END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Exam_Delete
    @ExamId bigint,
    @ActorUserId bigint
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Exams
    SET IsDeleted = 1, IsPublished = 0, UpdatedAt = SYSDATETIME(), UpdatedBy = @ActorUserId
    WHERE ExamId = @ExamId AND IsDeleted = 0;
END;
GO

-- Admin: Get questions for an exam
CREATE OR ALTER PROCEDURE dbo.sp_Exam_GetQuestions
    @ExamId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SELECT QuestionId, ExamId, QuestionText, OptionA, OptionB, OptionC, OptionD, CorrectOption, Marks, SortOrder
    FROM dbo.ExamQuestions
    WHERE ExamId = @ExamId AND IsDeleted = 0
    ORDER BY SortOrder, QuestionId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Exam_SaveQuestion
    @QuestionId bigint = NULL,
    @ExamId bigint,
    @QuestionText nvarchar(1500),
    @OptionA nvarchar(500),
    @OptionB nvarchar(500),
    @OptionC nvarchar(500),
    @OptionD nvarchar(500),
    @CorrectOption nchar(1),
    @Marks int = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET @CorrectOption = UPPER(LTRIM(RTRIM(@CorrectOption)));
    IF @CorrectOption NOT IN (N'A', N'B', N'C', N'D')
        THROW 50045, 'CorrectOption must be A, B, C, or D.', 1;
    IF @Marks < 1 SET @Marks = 1;

    IF @QuestionId IS NULL OR @QuestionId <= 0
    BEGIN
        DECLARE @NextOrder int = ISNULL((SELECT MAX(SortOrder) FROM dbo.ExamQuestions WHERE ExamId = @ExamId AND IsDeleted = 0), 0) + 1;
        INSERT dbo.ExamQuestions (ExamId, QuestionText, OptionA, OptionB, OptionC, OptionD, CorrectOption, Marks, SortOrder)
        VALUES (@ExamId, LTRIM(RTRIM(@QuestionText)), LTRIM(RTRIM(@OptionA)), LTRIM(RTRIM(@OptionB)), LTRIM(RTRIM(@OptionC)), LTRIM(RTRIM(@OptionD)), @CorrectOption, @Marks, @NextOrder);
        SELECT CAST(SCOPE_IDENTITY() AS bigint) AS QuestionId;
    END
    ELSE
    BEGIN
        UPDATE dbo.ExamQuestions
        SET QuestionText = LTRIM(RTRIM(@QuestionText)),
            OptionA = LTRIM(RTRIM(@OptionA)),
            OptionB = LTRIM(RTRIM(@OptionB)),
            OptionC = LTRIM(RTRIM(@OptionC)),
            OptionD = LTRIM(RTRIM(@OptionD)),
            CorrectOption = @CorrectOption,
            Marks = @Marks
        WHERE QuestionId = @QuestionId AND ExamId = @ExamId AND IsDeleted = 0;
        SELECT @QuestionId AS QuestionId;
    END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Exam_DeleteQuestion
    @QuestionId bigint
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.ExamQuestions SET IsDeleted = 1 WHERE QuestionId = @QuestionId;
END;
GO

-- Admin: View all student exam attempts / statuses
CREATE OR ALTER PROCEDURE dbo.sp_Exam_GetAttemptStatuses
    @UserId bigint,
    @ActorBranchId bigint = NULL,
    @ExamId bigint = NULL,
    @Search nvarchar(150) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsGlobal bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId = ur.RoleId
        WHERE ur.UserId = @UserId AND ur.IsDeleted = 0
          AND r.RoleName IN (N'Super Admin', N'Admin')
          AND r.IsActive = 1 AND r.IsDeleted = 0
    ) THEN 1 ELSE 0 END;

    SET @Search = NULLIF(LTRIM(RTRIM(@Search)), N'');

    SELECT
        a.AttemptId,
        a.ExamId,
        e.Title AS ExamTitle,
        a.StudentId,
        s.AdmissionNumber,
        s.RegistrationNumber,
        s.FullName AS StudentName,
        s.Phone,
        b.BranchName,
        c.CourseName,
        c.CourseCode,
        a.Status,
        a.TotalQuestions,
        a.CorrectAnswers,
        a.TotalMarks,
        a.ObtainedMarks,
        a.Percentage,
        a.Passed,
        a.StartedAt,
        a.SubmittedAt
    FROM dbo.StudentExamAttempts a
    JOIN dbo.Exams e ON e.ExamId = a.ExamId
    JOIN dbo.Students s ON s.StudentId = a.StudentId
    JOIN dbo.Branches b ON b.BranchId = a.BranchId
    LEFT JOIN dbo.Courses c ON c.CourseId = s.CourseId
    WHERE (@IsGlobal = 1 OR a.BranchId = @ActorBranchId)
      AND (@ExamId IS NULL OR a.ExamId = @ExamId)
      AND (
          @Search IS NULL
          OR s.FullName LIKE N'%' + @Search + N'%'
          OR s.AdmissionNumber LIKE N'%' + @Search + N'%'
          OR s.RegistrationNumber LIKE N'%' + @Search + N'%'
          OR e.Title LIKE N'%' + @Search + N'%'
      )
    ORDER BY COALESCE(a.SubmittedAt, a.StartedAt) DESC, a.AttemptId DESC;
END;
GO

-- Student: Get available published exams + student's latest attempt status
CREATE OR ALTER PROCEDURE dbo.sp_StudentExam_GetAvailable
    @StudentId bigint
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @BranchId bigint, @CourseId bigint;
    SELECT TOP 1 @BranchId = BranchId, @CourseId = CourseId
    FROM dbo.Students WHERE StudentId = @StudentId AND IsDeleted = 0;

    SELECT
        e.ExamId,
        e.Title,
        e.Description,
        e.CourseId,
        c.CourseName,
        c.CourseCode,
        e.DurationMinutes,
        e.PassPercentage,
        q.QuestionCount,
        q.TotalMarks,
        att.AttemptId AS LatestAttemptId,
        att.Status AS LatestStatus,
        att.ObtainedMarks AS LatestObtainedMarks,
        att.TotalMarks AS LatestTotalMarks,
        att.Percentage AS LatestPercentage,
        att.Passed AS LatestPassed,
        att.SubmittedAt AS LatestSubmittedAt
    FROM dbo.Exams e
    LEFT JOIN dbo.Courses c ON c.CourseId = e.CourseId
    CROSS APPLY (
        SELECT COUNT(*) AS QuestionCount, ISNULL(SUM(Marks), 0) AS TotalMarks
        FROM dbo.ExamQuestions eq
        WHERE eq.ExamId = e.ExamId AND eq.IsDeleted = 0
    ) q
    OUTER APPLY (
        SELECT TOP 1 AttemptId, Status, ObtainedMarks, TotalMarks, Percentage, Passed, SubmittedAt
        FROM dbo.StudentExamAttempts sa
        WHERE sa.ExamId = e.ExamId AND sa.StudentId = @StudentId
        ORDER BY sa.AttemptId DESC
    ) att
    WHERE e.IsDeleted = 0
      AND e.IsPublished = 1
      AND q.QuestionCount > 0
      AND (e.BranchId IS NULL OR e.BranchId = @BranchId)
      AND (e.CourseId IS NULL OR e.CourseId = @CourseId)
    ORDER BY e.CreatedAt DESC, e.ExamId DESC;
END;
GO

-- Student: Start exam attempt (returns attempt + questions without revealing CorrectOption)
CREATE OR ALTER PROCEDURE dbo.sp_StudentExam_Start
    @ExamId bigint,
    @StudentId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @BranchId bigint, @CourseId bigint;
    SELECT TOP 1 @BranchId = BranchId, @CourseId = CourseId
    FROM dbo.Students WHERE StudentId = @StudentId AND IsDeleted = 0 AND IsActive = 1;
    IF @BranchId IS NULL
        THROW 50046, 'Active student account not found.', 1;

    IF NOT EXISTS (
        SELECT 1 FROM dbo.Exams e
        WHERE e.ExamId = @ExamId AND e.IsDeleted = 0 AND e.IsPublished = 1
          AND (e.BranchId IS NULL OR e.BranchId = @BranchId)
          AND (e.CourseId IS NULL OR e.CourseId = @CourseId)
    )
        THROW 50047, 'This exam is not available for your account.', 1;

    DECLARE @TotalQuestions int, @TotalMarks int;
    SELECT @TotalQuestions = COUNT(*), @TotalMarks = ISNULL(SUM(Marks), 0)
    FROM dbo.ExamQuestions WHERE ExamId = @ExamId AND IsDeleted = 0;

    IF @TotalQuestions = 0
        THROW 50048, 'This exam has no questions yet.', 1;

    -- Reuse an existing InProgress attempt if present
    DECLARE @AttemptId bigint = (
        SELECT TOP 1 AttemptId
        FROM dbo.StudentExamAttempts
        WHERE ExamId = @ExamId AND StudentId = @StudentId AND Status = N'InProgress'
        ORDER BY AttemptId DESC
    );

    IF @AttemptId IS NULL
    BEGIN
        INSERT dbo.StudentExamAttempts (ExamId, StudentId, BranchId, Status, TotalQuestions, TotalMarks)
        VALUES (@ExamId, @StudentId, @BranchId, N'InProgress', @TotalQuestions, @TotalMarks);
        SET @AttemptId = SCOPE_IDENTITY();
    END;

    SELECT
        a.AttemptId,
        e.ExamId,
        e.Title,
        e.Description,
        e.DurationMinutes,
        e.PassPercentage,
        a.TotalQuestions,
        a.TotalMarks,
        a.StartedAt
    FROM dbo.StudentExamAttempts a
    JOIN dbo.Exams e ON e.ExamId = a.ExamId
    WHERE a.AttemptId = @AttemptId;

    SELECT QuestionId, ExamId, QuestionText, OptionA, OptionB, OptionC, OptionD, Marks, SortOrder
    FROM dbo.ExamQuestions
    WHERE ExamId = @ExamId AND IsDeleted = 0
    ORDER BY SortOrder, QuestionId;
END;
GO

-- Student: Submit answers JSON [{ "questionId": 1, "selectedOption": "A" }] and grade immediately
CREATE OR ALTER PROCEDURE dbo.sp_StudentExam_Submit
    @AttemptId bigint,
    @StudentId bigint,
    @AnswersJson nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRAN;

        DECLARE @ExamId bigint, @Status nvarchar(20), @PassPercentage decimal(5,2);
        SELECT TOP 1 @ExamId = a.ExamId, @Status = a.Status, @PassPercentage = e.PassPercentage
        FROM dbo.StudentExamAttempts a
        JOIN dbo.Exams e ON e.ExamId = a.ExamId
        WHERE a.AttemptId = @AttemptId AND a.StudentId = @StudentId;

        IF @ExamId IS NULL
            THROW 50049, 'Exam attempt not found.', 1;
        IF @Status = N'Completed'
            THROW 50050, 'This exam attempt has already been submitted.', 1;

        DELETE FROM dbo.StudentExamAnswers WHERE AttemptId = @AttemptId;

        ;WITH Submitted AS (
            SELECT
                TRY_CAST(JSON_VALUE(j.value, '$.questionId') AS bigint) AS QuestionId,
                UPPER(NULLIF(LTRIM(RTRIM(JSON_VALUE(j.value, '$.selectedOption'))), N'')) AS SelectedOption
            FROM OPENJSON(COALESCE(NULLIF(@AnswersJson, N''), N'[]')) j
        )
        INSERT dbo.StudentExamAnswers (AttemptId, QuestionId, SelectedOption, IsCorrect, MarksAwarded)
        SELECT
            @AttemptId,
            q.QuestionId,
            CASE WHEN s.SelectedOption IN (N'A', N'B', N'C', N'D') THEN s.SelectedOption ELSE NULL END,
            CASE WHEN s.SelectedOption = q.CorrectOption THEN 1 ELSE 0 END,
            CASE WHEN s.SelectedOption = q.CorrectOption THEN q.Marks ELSE 0 END
        FROM dbo.ExamQuestions q
        LEFT JOIN Submitted s ON s.QuestionId = q.QuestionId
        WHERE q.ExamId = @ExamId AND q.IsDeleted = 0;

        DECLARE @TotalQuestions int = 0, @CorrectAnswers int = 0, @TotalMarks int = 0, @ObtainedMarks int = 0;
        SELECT
            @TotalQuestions = COUNT(*),
            @CorrectAnswers = SUM(CASE WHEN ans.IsCorrect = 1 THEN 1 ELSE 0 END),
            @TotalMarks = ISNULL(SUM(q.Marks), 0),
            @ObtainedMarks = ISNULL(SUM(ans.MarksAwarded), 0)
        FROM dbo.ExamQuestions q
        LEFT JOIN dbo.StudentExamAnswers ans ON ans.AttemptId = @AttemptId AND ans.QuestionId = q.QuestionId
        WHERE q.ExamId = @ExamId AND q.IsDeleted = 0;

        DECLARE @Pct decimal(5,2) = CASE WHEN @TotalMarks > 0 THEN ROUND((@ObtainedMarks * 100.0) / @TotalMarks, 2) ELSE 0 END;
        DECLARE @Passed bit = CASE WHEN @Pct >= @PassPercentage THEN 1 ELSE 0 END;

        UPDATE dbo.StudentExamAttempts
        SET Status = N'Completed',
            TotalQuestions = @TotalQuestions,
            CorrectAnswers = @CorrectAnswers,
            TotalMarks = @TotalMarks,
            ObtainedMarks = @ObtainedMarks,
            Percentage = @Pct,
            Passed = @Passed,
            SubmittedAt = SYSDATETIME()
        WHERE AttemptId = @AttemptId;

        COMMIT TRAN;

        EXEC dbo.sp_StudentExam_GetResult @AttemptId = @AttemptId, @StudentId = @StudentId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

-- Student: View score & detailed answer review for a submitted attempt
CREATE OR ALTER PROCEDURE dbo.sp_StudentExam_GetResult
    @AttemptId bigint,
    @StudentId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        a.AttemptId,
        a.ExamId,
        e.Title AS ExamTitle,
        e.PassPercentage,
        a.Status,
        a.TotalQuestions,
        a.CorrectAnswers,
        a.TotalMarks,
        a.ObtainedMarks,
        a.Percentage,
        a.Passed,
        a.StartedAt,
        a.SubmittedAt
    FROM dbo.StudentExamAttempts a
    JOIN dbo.Exams e ON e.ExamId = a.ExamId
    WHERE a.AttemptId = @AttemptId AND a.StudentId = @StudentId;

    SELECT
        q.QuestionId,
        q.QuestionText,
        q.OptionA,
        q.OptionB,
        q.OptionC,
        q.OptionD,
        q.CorrectOption,
        q.Marks,
        ans.SelectedOption,
        ISNULL(ans.IsCorrect, 0) AS IsCorrect,
        ISNULL(ans.MarksAwarded, 0) AS MarksAwarded
    FROM dbo.ExamQuestions q
    JOIN dbo.StudentExamAttempts a ON a.ExamId = q.ExamId AND a.AttemptId = @AttemptId AND a.StudentId = @StudentId
    LEFT JOIN dbo.StudentExamAnswers ans ON ans.AttemptId = a.AttemptId AND ans.QuestionId = q.QuestionId
    WHERE q.IsDeleted = 0
    ORDER BY q.SortOrder, q.QuestionId;
END;
GO

-- Student: History of own exam attempts
CREATE OR ALTER PROCEDURE dbo.sp_StudentExam_GetMyAttempts
    @StudentId bigint
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        a.AttemptId,
        a.ExamId,
        e.Title AS ExamTitle,
        e.PassPercentage,
        a.Status,
        a.TotalQuestions,
        a.CorrectAnswers,
        a.TotalMarks,
        a.ObtainedMarks,
        a.Percentage,
        a.Passed,
        a.StartedAt,
        a.SubmittedAt
    FROM dbo.StudentExamAttempts a
    JOIN dbo.Exams e ON e.ExamId = a.ExamId
    WHERE a.StudentId = @StudentId
    ORDER BY COALESCE(a.SubmittedAt, a.StartedAt) DESC, a.AttemptId DESC;
END;
GO
