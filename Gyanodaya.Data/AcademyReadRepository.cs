using Dapper;
using System.Data;

namespace Gyanodaya.Data;

public sealed record DashboardSummaryRow(long StudentCount, long AdmissionCount,
    long PendingAdmissions, long CourseCount, decimal FeeCollection);
public sealed record DashboardKpiRow(
    int SelectedYear,
    long TotalEnquiries,
    long OpenEnquiries,
    long TotalRegistrations,
    long MonthlyRegistrations,
    long YearlyRegistrations,
    long ActiveCourses,
    decimal CurrentMonthCourseFee,
    decimal SelectedYearCourseFee,
    decimal TotalCourseFee);
public sealed record DashboardMonthRow(
    int MonthNumber, string MonthName, long RegistrationCount, long EnquiryCount, decimal TotalCourseFee);
public sealed record DashboardYearRow(
    int YearNumber, long RegistrationCount, long EnquiryCount, decimal TotalCourseFee);
public sealed record DashboardMonthlyCourseRow(
    int MonthNumber, long CourseId, string CourseName, string CourseCode, long RegistrationCount, decimal CourseFeeTotal);
public sealed record DashboardTopCourseRow(
    long CourseId, string CourseName, string CourseCode, long RegistrationCount, decimal TotalCourseFee);
public sealed record DashboardAnalyticsData(
    DashboardKpiRow Summary,
    IReadOnlyList<int> AvailableYears,
    IReadOnlyList<DashboardMonthRow> MonthlyTotals,
    IReadOnlyList<DashboardYearRow> YearlyTotals,
    IReadOnlyList<DashboardMonthlyCourseRow> MonthlyCourseRegistrations,
    IReadOnlyList<DashboardTopCourseRow> TopCourses);
public sealed record StudentRow(long StudentId, string AdmissionNumber, string? RegistrationNumber, string FullName,
    string? Email, string? Phone, DateTime? DateOfBirth, bool IsActive, string BranchName, DateTime CreatedAt);
public sealed record PagedStudentRow(
    long StudentId, string AdmissionNumber, string? RegistrationNumber, string FullName,
    string? Email, string? Phone, DateTime? DateOfBirth, DateTime? AdmissionDate, decimal? CourseFee,
    decimal AdmissionAmount, decimal MonthlyAmount, int? DurationMonths,
    string? CourseName, string? CourseCode, bool IsActive, string BranchName, DateTime CreatedAt,
    long? CertificateRequestId, string? CertificateStatus, string? CertificateNumber,
    string? VerificationKey, string? CertificateSource, string? CertificateFileName);
public sealed record PagedStudentsResult(IReadOnlyList<PagedStudentRow> Items, long TotalCount, int Page, int PageSize);
public sealed record StudentAdmissionFormRow(
    long StudentId, string AdmissionNumber, string? RegistrationNumber, string? Title, string FullName,
    string? Relationship, string? FatherName, string? MotherName, string? Gender, DateTime? DateOfBirth,
    string? Email, string? Phone, string? GuardianPhone, string? ProtectedAadhaar,
    string? LearningMode, string? HigherEducation, string? Category,
    string? Address, string? Country, string? State, string? District, string? PinCode,
    string? SheetNo, string? RegisteredUnder, decimal? CourseFee, decimal AdmissionAmount, decimal MonthlyAmount,
    DateTime? AdmissionDate, DateTime CreatedAt,
    string BranchName, string BranchCode, string? BranchAddress, string? BranchPhone,
    string? CourseName, string? CourseCode, int? DurationMonths, string? BatchName,
    byte[]? PhotoData, string? PhotoContentType, byte[]? SignatureData, string? SignatureContentType);
public sealed record AdmissionRow(long AdmissionId, string? RegistrationNumber, string ApplicantName, string? Email,
    string? Phone, string Status, string? CourseName, string BranchName, DateTime CreatedAt);
public sealed record CourseOptionRow(long CourseId, string CourseName, string CourseCode, int? DurationMonths, decimal? DefaultFee, long? BranchId);
public sealed record BatchOptionRow(long BatchId, string BatchName);
public sealed record PublicCourseRow(long CourseId, string CourseName, string CourseCode, int? DurationMonths, decimal? DefaultFee);
public sealed record PublicStatsRow(long ActiveCourses, long ActiveBranches, long RegisteredStudents, long IssuedCertificates);
public sealed record PublicAnnouncementRow(long AnnouncementId, string OffersText, string NotificationsText, string DefaultMode, bool IsEnabled, DateTime UpdatedAt);
public sealed record PublicHomeData(IReadOnlyList<PublicCourseRow> Courses, PublicStatsRow Stats, PublicAnnouncementRow? Announcement);
public sealed record PublicVerifyCertificateRow(
    string StudentName, string AdmissionNumber, string? RegistrationNumber,
    string? CourseName, string? CourseCode, string BranchName, string BranchCode,
    string? CertificateStatus, string? CertificateNumber, string? VerificationKey, DateTime? IssuedAt);

public sealed record StudentExportRow(
    long StudentId, string? RegistrationNumber, string AdmissionNumber, string? Title, string FullName,
    string? FatherName, string? MotherName, string? Gender, DateTime? DateOfBirth,
    string? Email, string? Phone, string? GuardianPhone,
    string? CourseName, string? CourseCode, int? DurationMonths, string? BatchName,
    decimal? CourseFee, decimal AdmissionAmount, decimal MonthlyAmount, DateTime? AdmissionDate,
    string? LearningMode, string? Category, string? RegisteredUnder, string? SheetNo,
    string? Address, string? District, string? State, string? Country, string? PinCode,
    string BranchName, bool IsActive, DateTime CreatedAt);

public interface IAcademyReadRepository
{
    Task<DashboardSummaryRow> GetDashboardSummaryAsync(long userId, long? branchId);
    Task<DashboardAnalyticsData> GetDashboardAnalyticsAsync(long userId, long? branchId, int? year);
    Task<IReadOnlyList<StudentRow>> GetStudentsAsync(long userId, long? branchId);
    Task<PagedStudentsResult> GetStudentsPagedAsync(long userId, long? branchId, string? search, int page, int pageSize);
    Task<IReadOnlyList<StudentExportRow>> GetStudentsForExportAsync(long userId, long? branchId, string? search);
    Task<StudentAdmissionFormRow?> GetStudentAdmissionFormAsync(long studentId, long userId, long? branchId);
    Task<IReadOnlyList<AdmissionRow>> GetAdmissionsAsync(long userId, long? branchId, int take);
    Task<IReadOnlyList<CourseOptionRow>> GetRegistrationCoursesAsync(long userId, long? branchId);
    Task<IReadOnlyList<BatchOptionRow>> GetBatchesAsync(long courseId, long userId, long? branchId);
    Task<PublicHomeData> GetPublicHomeAsync();
    Task<PublicVerifyCertificateRow?> VerifyCertificateAsync(string code);
}

public sealed class AcademyReadRepository : IAcademyReadRepository
{
    private readonly DapperContext _context;

    public AcademyReadRepository(DapperContext context) => _context = context;

    public async Task<DashboardSummaryRow> GetDashboardSummaryAsync(long userId, long? branchId)
    {
        using var db = _context.CreateConnection();
        return await db.QuerySingleAsync<DashboardSummaryRow>("dbo.sp_Dashboard_GetSummary",
            new { UserId = userId, BranchId = branchId }, commandType: CommandType.StoredProcedure);
    }

    public async Task<DashboardAnalyticsData> GetDashboardAnalyticsAsync(long userId, long? branchId, int? year)
    {
        using var db = _context.CreateConnection();
        using var grid = await db.QueryMultipleAsync("dbo.sp_Dashboard_GetAnalytics",
            new { UserId = userId, BranchId = branchId, Year = year },
            commandType: CommandType.StoredProcedure);
        var summary = await grid.ReadSingleAsync<DashboardKpiRow>();
        var years = (await grid.ReadAsync<int>()).ToList();
        var monthly = (await grid.ReadAsync<DashboardMonthRow>()).ToList();
        var yearly = (await grid.ReadAsync<DashboardYearRow>()).ToList();
        var monthlyCourse = (await grid.ReadAsync<DashboardMonthlyCourseRow>()).ToList();
        var topCourses = (await grid.ReadAsync<DashboardTopCourseRow>()).ToList();
        return new DashboardAnalyticsData(summary, years, monthly, yearly, monthlyCourse, topCourses);
    }

    public async Task<IReadOnlyList<StudentRow>> GetStudentsAsync(long userId, long? branchId)
    {
        using var db = _context.CreateConnection();
        var students = await db.QueryAsync<StudentRow>("dbo.sp_Student_GetAll",
            new { UserId = userId, BranchId = branchId }, commandType: CommandType.StoredProcedure);
        return students.ToList();
    }

    public async Task<PagedStudentsResult> GetStudentsPagedAsync(long userId, long? branchId, string? search, int page, int pageSize)
    {
        using var db = _context.CreateConnection();
        using var grid = await db.QueryMultipleAsync("dbo.sp_Student_GetPaged",
            new { UserId = userId, BranchId = branchId, Search = search, Page = page, PageSize = pageSize },
            commandType: CommandType.StoredProcedure);
        var totalCount = await grid.ReadSingleAsync<long>();
        var items = (await grid.ReadAsync<PagedStudentRow>()).ToList();
        return new PagedStudentsResult(items, totalCount, page, pageSize);
    }

    public async Task<IReadOnlyList<StudentExportRow>> GetStudentsForExportAsync(long userId, long? branchId, string? search)
    {
        using var db = _context.CreateConnection();
        var rows = await db.QueryAsync<StudentExportRow>("dbo.sp_Student_GetAllForExport",
            new { UserId = userId, BranchId = branchId, Search = search },
            commandType: CommandType.StoredProcedure);
        return rows.ToList();
    }

    public async Task<StudentAdmissionFormRow?> GetStudentAdmissionFormAsync(long studentId, long userId, long? branchId)
    {
        using var db = _context.CreateConnection();
        return await db.QueryFirstOrDefaultAsync<StudentAdmissionFormRow>("dbo.sp_Student_GetAdmissionForm",
            new { StudentId = studentId, UserId = userId, BranchId = branchId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<IReadOnlyList<AdmissionRow>> GetAdmissionsAsync(long userId, long? branchId, int take)
    {
        using var db = _context.CreateConnection();
        var admissions = await db.QueryAsync<AdmissionRow>("dbo.sp_Admission_GetAll",
            new { UserId = userId, BranchId = branchId, Take = take }, commandType: CommandType.StoredProcedure);
        return admissions.ToList();
    }

    public async Task<IReadOnlyList<CourseOptionRow>> GetRegistrationCoursesAsync(long userId, long? branchId)
    {
        using var db = _context.CreateConnection();
        var courses = await db.QueryAsync<CourseOptionRow>("dbo.sp_Course_GetAvailableForRegistration",
            new { UserId = userId, BranchId = branchId }, commandType: CommandType.StoredProcedure);
        return courses.ToList();
    }

    public async Task<IReadOnlyList<BatchOptionRow>> GetBatchesAsync(long courseId, long userId, long? branchId)
    {
        using var db = _context.CreateConnection();
        var batches = await db.QueryAsync<BatchOptionRow>("dbo.sp_Batch_GetByCourse",
            new { CourseId = courseId, UserId = userId, BranchId = branchId },
            commandType: CommandType.StoredProcedure);
        return batches.ToList();
    }

    public async Task<PublicHomeData> GetPublicHomeAsync()
    {
        using var db = _context.CreateConnection();
        using var grid = await db.QueryMultipleAsync("dbo.sp_Public_GetHomeData", commandType: CommandType.StoredProcedure);
        var courses = (await grid.ReadAsync<PublicCourseRow>()).ToList();
        var stats = await grid.ReadSingleAsync<PublicStatsRow>();
        var announcement = await grid.ReadFirstOrDefaultAsync<PublicAnnouncementRow>();
        return new PublicHomeData(courses, stats, announcement);
    }

    public async Task<PublicVerifyCertificateRow?> VerifyCertificateAsync(string code)
    {
        using var db = _context.CreateConnection();
        return await db.QueryFirstOrDefaultAsync<PublicVerifyCertificateRow>("dbo.sp_Public_VerifyCertificate",
            new { Code = code.Trim() },
            commandType: CommandType.StoredProcedure);
    }
}
