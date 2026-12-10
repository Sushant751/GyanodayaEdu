using Gyanodaya.Data;
using Microsoft.AspNetCore.DataProtection;
using Microsoft.Extensions.Configuration;
using System.Security.Cryptography;

namespace Gyanodaya.Business;

public sealed record CertificateDownloadResult(
    long CertificateRequestId,
    long BranchId,
    string Status,
    string? CertificateNumber,
    string FileName,
    string ContentType,
    byte[] Data);

public interface ICertificateService
{
    Task<long> RequestAsync(long studentId, long actorUserId, long? actorBranchId, bool isGlobalActor, string? remarks);
    Task<IReadOnlyList<CertificateRequestRow>> GetRequestsAsync(
        long actorUserId, long? actorBranchId, bool isGlobalActor, string? status, string? search);
    Task<string> ReviewAsync(long certificateRequestId, bool approve, string? remarks, long actorUserId);
    Task<CertificateIssueResultRow> UploadAsync(
        long certificateRequestId, string fileName, string contentType, byte[] data, long actorUserId);
    Task<CertificateIssueResultRow> GenerateAsync(long certificateRequestId, string? performanceNote, long actorUserId);
    Task<CertificateDownloadResult?> GetDownloadAsync(long certificateRequestId);
}

public sealed class CertificateService : ICertificateService
{
    private readonly ICertificateRepository _repository;
    private readonly IDataProtector _protector;
    private readonly string _publicBaseUrl;

    public CertificateService(
        ICertificateRepository repository,
        IDataProtectionProvider protectionProvider,
        IConfiguration configuration)
    {
        _repository = repository;
        _protector = protectionProvider.CreateProtector("Gyanodaya.Certificate.Document.v1");
        _publicBaseUrl = (configuration["App:PublicBaseUrl"] ?? "http://localhost:5173").TrimEnd('/');
    }

    public Task<long> RequestAsync(long studentId, long actorUserId, long? actorBranchId, bool isGlobalActor, string? remarks) =>
        _repository.RequestAsync(studentId, actorUserId, actorBranchId, isGlobalActor, remarks);

    public Task<IReadOnlyList<CertificateRequestRow>> GetRequestsAsync(
        long actorUserId, long? actorBranchId, bool isGlobalActor, string? status, string? search) =>
        _repository.GetRequestsAsync(actorUserId, actorBranchId, isGlobalActor, status, search);

    public Task<string> ReviewAsync(long certificateRequestId, bool approve, string? remarks, long actorUserId) =>
        _repository.ReviewAsync(certificateRequestId, approve, remarks, actorUserId);

    public Task<CertificateIssueResultRow> UploadAsync(
        long certificateRequestId, string fileName, string contentType, byte[] data, long actorUserId)
    {
        var protectedBytes = _protector.Protect(data);
        return _repository.IssueAsync(
            certificateRequestId,
            "Uploaded",
            Path.GetFileName(fileName),
            contentType,
            protectedBytes,
            null,
            actorUserId);
    }

    public async Task<CertificateIssueResultRow> GenerateAsync(long certificateRequestId, string? performanceNote, long actorUserId)
    {
        var data = await _repository.GetGenerationDataAsync(certificateRequestId)
            ?? throw new InvalidOperationException("Certificate request not found.");

        if (!data.Status.Equals("Approved", StringComparison.OrdinalIgnoreCase) &&
            !data.Status.Equals("Issued", StringComparison.OrdinalIgnoreCase))
        {
            throw new InvalidOperationException("Admin must approve the certificate request before generating a certificate.");
        }

        var certNumber = string.IsNullOrWhiteSpace(data.CertificateNumber)
            ? $"CERT-{DateTime.UtcNow:yyyy}-{certificateRequestId:D6}"
            : data.CertificateNumber;

        var verificationKey = string.IsNullOrWhiteSpace(data.VerificationKey)
            ? GenerateVerificationKey()
            : data.VerificationKey;

        var verifyUrl = $"{_publicBaseUrl}/?verify={Uri.EscapeDataString(verificationKey)}";
        var pdfBytes = CertificatePdfGenerator.BuildA4LandscapeCertificate(
            data, certNumber, verificationKey, verifyUrl, performanceNote);
        var fileName = $"{data.AdmissionNumber}-Certificate.pdf";
        var protectedBytes = _protector.Protect(pdfBytes);

        return await _repository.IssueAsync(
            certificateRequestId,
            "Generated",
            fileName,
            "application/pdf",
            protectedBytes,
            verificationKey,
            actorUserId);
    }

    private static string GenerateVerificationKey() =>
        $"KEY-{Convert.ToHexString(RandomNumberGenerator.GetBytes(6))}";

    public async Task<CertificateDownloadResult?> GetDownloadAsync(long certificateRequestId)
    {
        var row = await _repository.GetFileAsync(certificateRequestId);
        if (row is null || row.CertificateData is null || !row.Status.Equals("Issued", StringComparison.OrdinalIgnoreCase))
            return null;

        var bytes = _protector.Unprotect(row.CertificateData);
        var fileName = string.IsNullOrWhiteSpace(row.CertificateFileName)
            ? $"certificate-{row.CertificateRequestId}.pdf"
            : Path.GetFileName(row.CertificateFileName);
        var contentType = string.IsNullOrWhiteSpace(row.CertificateContentType)
            ? "application/pdf"
            : row.CertificateContentType;

        return new CertificateDownloadResult(
            row.CertificateRequestId,
            row.BranchId,
            row.Status,
            row.CertificateNumber,
            fileName,
            contentType,
            bytes);
    }
}
