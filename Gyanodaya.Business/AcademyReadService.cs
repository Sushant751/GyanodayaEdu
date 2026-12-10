using Gyanodaya.Data;
using Microsoft.AspNetCore.DataProtection;

namespace Gyanodaya.Business;

public sealed record DashboardSummaryResponse(long StudentCount, long AdmissionCount,
    long PendingAdmissions, long CourseCount, decimal FeeCollection);
public sealed record StudentResponse(long StudentId, string AdmissionNumber, string? RegistrationNumber, string FullName,
    string? Email, string? Phone, DateTime? DateOfBirth, bool IsActive, string BranchName, DateTime CreatedAt);
public sealed record PagedStudentItemResponse(
    long StudentId, string AdmissionNumber, string? RegistrationNumber, string FullName,
    string? Email, string? Phone, DateTime? DateOfBirth, DateTime? AdmissionDate, decimal? CourseFee,
    decimal AdmissionAmount, decimal MonthlyAmount, int? DurationMonths,
    string? CourseName, string? CourseCode, bool IsActive, string BranchName, DateTime CreatedAt,
    long? CertificateRequestId, string? CertificateStatus, string? CertificateNumber,
    string? VerificationKey, string? CertificateSource, string? CertificateFileName);
public sealed record PagedStudentsResponse(
    IReadOnlyList<PagedStudentItemResponse> Items, long TotalCount, int Page, int PageSize, int TotalPages);
public sealed record StudentAdmissionFormResponse(
    long StudentId, string AdmissionNumber, string? RegistrationNumber, string? Title, string FullName,
    string? Relationship, string? FatherName, string? MotherName, string? Gender, DateTime? DateOfBirth,
    string? Email, string? Phone, string? GuardianPhone, string? MaskedAadhaar,
    string? LearningMode, string? HigherEducation, string? Category,
    string? Address, string? Country, string? State, string? District, string? PinCode,
    string? SheetNo, string? RegisteredUnder, decimal? CourseFee, decimal AdmissionAmount, decimal MonthlyAmount,
    DateTime? AdmissionDate, DateTime CreatedAt,
    string BranchName, string BranchCode, string? BranchAddress, string? BranchPhone,
    string? CourseName, string? CourseCode, int? DurationMonths, string? BatchName,
    string? PhotoDataUrl, string? SignatureDataUrl);
public sealed record AdmissionResponse(long AdmissionId, string? RegistrationNumber, string ApplicantName, string? Email,
    string? Phone, string Status, string? CourseName, string BranchName, DateTime CreatedAt);
public sealed record CourseOptionResponse(long CourseId, string CourseName, string CourseCode, int? DurationMonths, decimal? DefaultFee, long? BranchId);
public sealed record BatchOptionResponse(long BatchId, string BatchName);

public interface IAcademyReadService
{
    Task<DashboardSummaryResponse> GetDashboardSummaryAsync(long userId, long? branchId);
    Task<DashboardAnalyticsData> GetDashboardAnalyticsAsync(long userId, long? branchId, int? year);
    Task<IReadOnlyList<StudentResponse>> GetStudentsAsync(long userId, long? branchId);
    Task<PagedStudentsResponse> GetStudentsPagedAsync(long userId, long? branchId, string? search, int page, int pageSize);
    Task<IReadOnlyList<StudentExportRow>> GetStudentsForExportAsync(long userId, long? branchId, string? search);
    Task<StudentAdmissionFormResponse?> GetStudentAdmissionFormAsync(long studentId, long userId, long? branchId);
    Task<IReadOnlyList<AdmissionResponse>> GetAdmissionsAsync(long userId, long? branchId, int take);
    Task<IReadOnlyList<CourseOptionResponse>> GetRegistrationCoursesAsync(long userId, long? branchId);
    Task<IReadOnlyList<BatchOptionResponse>> GetBatchesAsync(long courseId, long userId, long? branchId);
    Task<PublicHomeData> GetPublicHomeAsync();
    Task<PublicVerifyCertificateRow?> VerifyCertificateAsync(string code);
}

public sealed class AcademyReadService : IAcademyReadService
{
    private readonly IAcademyReadRepository _repository;
    private readonly IDataProtector _protector;

    public AcademyReadService(IAcademyReadRepository repository, IDataProtectionProvider protectionProvider)
    {
        _repository = repository;
        _protector = protectionProvider.CreateProtector("Gyanodaya.Student.Aadhaar.v1");
    }

    public async Task<DashboardSummaryResponse> GetDashboardSummaryAsync(long userId, long? branchId)
    {
        var result = await _repository.GetDashboardSummaryAsync(userId, branchId);
        return new DashboardSummaryResponse(result.StudentCount, result.AdmissionCount,
            result.PendingAdmissions, result.CourseCount, result.FeeCollection);
    }

    public Task<DashboardAnalyticsData> GetDashboardAnalyticsAsync(long userId, long? branchId, int? year) =>
        _repository.GetDashboardAnalyticsAsync(userId, branchId, year);

    public async Task<IReadOnlyList<StudentResponse>> GetStudentsAsync(long userId, long? branchId)
    {
        var students = await _repository.GetStudentsAsync(userId, branchId);
        return students.Select(x => new StudentResponse(x.StudentId, x.AdmissionNumber, x.RegistrationNumber, x.FullName,
            x.Email, x.Phone, x.DateOfBirth, x.IsActive, x.BranchName, x.CreatedAt)).ToList();
    }

    public async Task<PagedStudentsResponse> GetStudentsPagedAsync(long userId, long? branchId, string? search, int page, int pageSize)
    {
        var safePage = Math.Max(1, page);
        var safePageSize = Math.Clamp(pageSize, 1, 100);
        var result = await _repository.GetStudentsPagedAsync(userId, branchId, search, safePage, safePageSize);
        var totalPages = result.TotalCount == 0 ? 1 : (int)Math.Ceiling((double)result.TotalCount / safePageSize);
        var items = result.Items.Select(x => new PagedStudentItemResponse(
            x.StudentId, x.AdmissionNumber, x.RegistrationNumber, x.FullName, x.Email, x.Phone,
            x.DateOfBirth, x.AdmissionDate, x.CourseFee, x.AdmissionAmount, x.MonthlyAmount, x.DurationMonths,
            x.CourseName, x.CourseCode,
            x.IsActive, x.BranchName, x.CreatedAt,
            x.CertificateRequestId, x.CertificateStatus, x.CertificateNumber,
            x.VerificationKey, x.CertificateSource, x.CertificateFileName)).ToList();
        return new PagedStudentsResponse(items, result.TotalCount, safePage, safePageSize, totalPages);
    }

    public Task<IReadOnlyList<StudentExportRow>> GetStudentsForExportAsync(long userId, long? branchId, string? search) =>
        _repository.GetStudentsForExportAsync(userId, branchId, search);

    public async Task<StudentAdmissionFormResponse?> GetStudentAdmissionFormAsync(long studentId, long userId, long? branchId)
    {
        var row = await _repository.GetStudentAdmissionFormAsync(studentId, userId, branchId);
        if (row is null) return null;

        return new StudentAdmissionFormResponse(
            row.StudentId, row.AdmissionNumber, row.RegistrationNumber, row.Title, row.FullName,
            row.Relationship, row.FatherName, row.MotherName, row.Gender, row.DateOfBirth,
            row.Email, row.Phone, row.GuardianPhone, MaskAadhaar(row.ProtectedAadhaar),
            row.LearningMode, row.HigherEducation, row.Category,
            row.Address, row.Country, row.State, row.District, row.PinCode,
            row.SheetNo, row.RegisteredUnder, row.CourseFee, row.AdmissionAmount, row.MonthlyAmount,
            row.AdmissionDate, row.CreatedAt,
            row.BranchName, row.BranchCode, row.BranchAddress, row.BranchPhone,
            row.CourseName, row.CourseCode, row.DurationMonths, row.BatchName,
            ToDataUrl(row.PhotoData, row.PhotoContentType),
            ToDataUrl(row.SignatureData, row.SignatureContentType));
    }

    public async Task<IReadOnlyList<AdmissionResponse>> GetAdmissionsAsync(long userId, long? branchId, int take)
    {
        var admissions = await _repository.GetAdmissionsAsync(userId, branchId, take);
        return admissions.Select(x => new AdmissionResponse(x.AdmissionId, x.RegistrationNumber, x.ApplicantName, x.Email,
            x.Phone, x.Status, x.CourseName, x.BranchName, x.CreatedAt)).ToList();
    }

    public async Task<IReadOnlyList<CourseOptionResponse>> GetRegistrationCoursesAsync(long userId, long? branchId)
    {
        var courses = await _repository.GetRegistrationCoursesAsync(userId, branchId);
        return courses.Select(x => new CourseOptionResponse(x.CourseId, x.CourseName, x.CourseCode, x.DurationMonths, x.DefaultFee, x.BranchId)).ToList();
    }

    public async Task<IReadOnlyList<BatchOptionResponse>> GetBatchesAsync(long courseId, long userId, long? branchId)
    {
        var batches = await _repository.GetBatchesAsync(courseId, userId, branchId);
        return batches.Select(x => new BatchOptionResponse(x.BatchId, x.BatchName)).ToList();
    }

    public Task<PublicHomeData> GetPublicHomeAsync() => _repository.GetPublicHomeAsync();

    public Task<PublicVerifyCertificateRow?> VerifyCertificateAsync(string code) => _repository.VerifyCertificateAsync(code);

    private string? MaskAadhaar(string? protectedValue)
    {
        if (string.IsNullOrWhiteSpace(protectedValue)) return null;
        try
        {
            var raw = _protector.Unprotect(protectedValue).Trim();
            return raw.Length >= 4 ? $"XXXX-XXXX-{raw[^4..]}" : "XXXX";
        }
        catch
        {
            return null;
        }
    }

    private string? ToDataUrl(byte[]? protectedData, string? contentType)
    {
        if (protectedData is null || protectedData.Length == 0 || string.IsNullOrWhiteSpace(contentType))
            return null;
        try
        {
            var rawBytes = _protector.Unprotect(protectedData);
            return $"data:{contentType};base64,{Convert.ToBase64String(rawBytes)}";
        }
        catch
        {
            return null;
        }
    }
}
