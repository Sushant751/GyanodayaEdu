using Gyanodaya.Data;

namespace Gyanodaya.Business;

public sealed record EnquiryResponse(
    long EnquiryId,
    long BranchId,
    string BranchName,
    long? CourseId,
    string? CourseName,
    string? CourseCode,
    string StudentName,
    string? MobileNumber,
    string? AlternativeMobileNumber,
    string? Email,
    string? Address,
    string? Remarks,
    string Status,
    DateTime CreatedAt);

public sealed record EnquiryUpsertRequest(
    long? BranchId,
    long CourseId,
    string StudentName,
    string MobileNumber,
    string? AlternativeMobileNumber,
    string Email,
    string Address,
    string Remarks,
    string? Status = "Enquiry");

public sealed record PagedEnquiriesResponse(
    IReadOnlyList<EnquiryResponse> Items,
    long TotalCount,
    int Page,
    int PageSize,
    int TotalPages);

public interface IEnquiryService
{
    Task<IReadOnlyList<EnquiryResponse>> GetAllAsync(long userId, long? branchId, string? search);
    Task<PagedEnquiriesResponse> GetPagedAsync(long userId, long? branchId, string? search, int page, int pageSize);
    Task<long> CreateAsync(EnquiryUpsertRequest request, long? branchId, long actorUserId);
    Task<bool> UpdateAsync(long enquiryId, EnquiryUpsertRequest request, long actorUserId);
    Task<bool> DeleteAsync(long enquiryId, long actorUserId);
}

public sealed class EnquiryService : IEnquiryService
{
    private readonly IEnquiryRepository _repository;

    public EnquiryService(IEnquiryRepository repository) => _repository = repository;

    public async Task<IReadOnlyList<EnquiryResponse>> GetAllAsync(long userId, long? branchId, string? search)
    {
        var rows = await _repository.GetAllAsync(userId, branchId, search);
        return rows.Select(Map).ToList();
    }

    public async Task<PagedEnquiriesResponse> GetPagedAsync(long userId, long? branchId, string? search, int page, int pageSize)
    {
        var safePage = Math.Max(1, page);
        var safePageSize = Math.Clamp(pageSize, 1, 100);
        var result = await _repository.GetPagedAsync(userId, branchId, search, safePage, safePageSize);
        var totalPages = result.TotalCount == 0 ? 1 : (int)Math.Ceiling((double)result.TotalCount / safePageSize);
        return new PagedEnquiriesResponse(result.Items.Select(Map).ToList(), result.TotalCount, safePage, safePageSize, totalPages);
    }

    private static EnquiryResponse Map(EnquiryRow r) => new(
        r.EnquiryId, r.BranchId, r.BranchName, r.CourseId, r.CourseName, r.CourseCode,
        r.StudentName, r.MobileNumber, r.AlternativeMobileNumber, r.Email,
        r.Address, r.Remarks, r.Status, r.CreatedAt);

    public Task<long> CreateAsync(EnquiryUpsertRequest request, long? branchId, long actorUserId) =>
        _repository.CreateAsync(
            branchId,
            request.CourseId,
            request.StudentName.Trim(),
            request.MobileNumber.Trim(),
            string.IsNullOrWhiteSpace(request.AlternativeMobileNumber) ? null : request.AlternativeMobileNumber.Trim(),
            request.Email.Trim(),
            request.Address.Trim(),
            request.Remarks.Trim(),
            actorUserId);

    public Task<bool> UpdateAsync(long enquiryId, EnquiryUpsertRequest request, long actorUserId) =>
        _repository.UpdateAsync(
            enquiryId,
            request.CourseId,
            request.StudentName.Trim(),
            request.MobileNumber.Trim(),
            string.IsNullOrWhiteSpace(request.AlternativeMobileNumber) ? null : request.AlternativeMobileNumber.Trim(),
            request.Email.Trim(),
            request.Address.Trim(),
            request.Remarks.Trim(),
            string.IsNullOrWhiteSpace(request.Status) ? "Enquiry" : request.Status.Trim(),
            actorUserId);

    public Task<bool> DeleteAsync(long enquiryId, long actorUserId) =>
        _repository.DeleteAsync(enquiryId, actorUserId);
}
