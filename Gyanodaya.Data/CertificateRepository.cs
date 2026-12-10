using Dapper;
using System.Data;

namespace Gyanodaya.Data;

public sealed record CertificateRequestRow(
    long CertificateRequestId,
    long StudentId,
    long BranchId,
    string AdmissionNumber,
    string? RegistrationNumber,
    string StudentName,
    string? Phone,
    string? CourseName,
    string? CourseCode,
    string BranchName,
    string BranchCode,
    string Status,
    string? CertificateNumber,
    string? VerificationKey,
    string? Remarks,
    DateTime RequestedAt,
    string RequestedByName,
    DateTime? ApprovedAt,
    string? ApprovedByName,
    string? CertificateSource,
    string? CertificateFileName,
    DateTime? IssuedAt,
    string? IssuedByName,
    bool HasCertificateFile);

public sealed record CertificateGenerationDataRow(
    long CertificateRequestId,
    string Status,
    string? CertificateNumber,
    string? VerificationKey,
    long BranchId,
    long StudentId,
    string? Title,
    string StudentName,
    string? FatherName,
    string AdmissionNumber,
    string? RegistrationNumber,
    DateTime? AdmissionDate,
    string? CourseName,
    string? CourseCode,
    int? DurationMonths,
    string BranchName,
    string BranchCode,
    string? BranchAddress);

public sealed record CertificateIssueResultRow(
    long CertificateRequestId,
    string CertificateNumber,
    string VerificationKey,
    string CertificateFileName);

public sealed record CertificateFileRow(
    long CertificateRequestId,
    long BranchId,
    string Status,
    string? CertificateNumber,
    string? CertificateSource,
    string? CertificateFileName,
    string? CertificateContentType,
    byte[]? CertificateData);

public interface ICertificateRepository
{
    Task<long> RequestAsync(long studentId, long actorUserId, long? actorBranchId, bool isGlobalActor, string? remarks);
    Task<IReadOnlyList<CertificateRequestRow>> GetRequestsAsync(
        long actorUserId, long? actorBranchId, bool isGlobalActor, string? status, string? search);
    Task<string> ReviewAsync(long certificateRequestId, bool approve, string? remarks, long actorUserId);
    Task<CertificateGenerationDataRow?> GetGenerationDataAsync(long certificateRequestId);
    Task<CertificateIssueResultRow> IssueAsync(
        long certificateRequestId, string source, string fileName, string contentType, byte[] protectedData, string? verificationKey, long actorUserId);
    Task<CertificateFileRow?> GetFileAsync(long certificateRequestId);
}

public sealed class CertificateRepository : ICertificateRepository
{
    private readonly DapperContext _context;

    public CertificateRepository(DapperContext context) => _context = context;

    public async Task<long> RequestAsync(long studentId, long actorUserId, long? actorBranchId, bool isGlobalActor, string? remarks)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<long>("dbo.sp_Certificate_Request",
            new
            {
                StudentId = studentId,
                ActorUserId = actorUserId,
                ActorBranchId = actorBranchId,
                IsGlobalActor = isGlobalActor,
                Remarks = remarks
            },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<IReadOnlyList<CertificateRequestRow>> GetRequestsAsync(
        long actorUserId, long? actorBranchId, bool isGlobalActor, string? status, string? search)
    {
        using var db = _context.CreateConnection();
        var rows = await db.QueryAsync<CertificateRequestRow>("dbo.sp_Certificate_GetRequests",
            new
            {
                ActorUserId = actorUserId,
                ActorBranchId = actorBranchId,
                IsGlobalActor = isGlobalActor,
                Status = status,
                Search = search
            },
            commandType: CommandType.StoredProcedure);
        return rows.ToList();
    }

    public async Task<string> ReviewAsync(long certificateRequestId, bool approve, string? remarks, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<string>("dbo.sp_Certificate_Review",
            new
            {
                CertificateRequestId = certificateRequestId,
                Approve = approve,
                Remarks = remarks,
                ActorUserId = actorUserId
            },
            commandType: CommandType.StoredProcedure) ?? string.Empty;
    }

    public async Task<CertificateGenerationDataRow?> GetGenerationDataAsync(long certificateRequestId)
    {
        using var db = _context.CreateConnection();
        return await db.QueryFirstOrDefaultAsync<CertificateGenerationDataRow>("dbo.sp_Certificate_GetGenerationData",
            new { CertificateRequestId = certificateRequestId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<CertificateIssueResultRow> IssueAsync(
        long certificateRequestId, string source, string fileName, string contentType, byte[] protectedData, string? verificationKey, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.QuerySingleAsync<CertificateIssueResultRow>("dbo.sp_Certificate_Issue",
            new
            {
                CertificateRequestId = certificateRequestId,
                CertificateSource = source,
                CertificateFileName = fileName,
                CertificateContentType = contentType,
                CertificateData = protectedData,
                VerificationKey = verificationKey,
                ActorUserId = actorUserId
            },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<CertificateFileRow?> GetFileAsync(long certificateRequestId)
    {
        using var db = _context.CreateConnection();
        return await db.QueryFirstOrDefaultAsync<CertificateFileRow>("dbo.sp_Certificate_GetFile",
            new { CertificateRequestId = certificateRequestId },
            commandType: CommandType.StoredProcedure);
    }
}
