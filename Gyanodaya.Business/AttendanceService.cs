using Gyanodaya.Data;

namespace Gyanodaya.Business;

public sealed record AttendanceMarkItemRequest(long StudentId, string Status, string? Remarks);
public sealed record AttendanceBulkSaveRequest(DateTime AttendanceDate, IReadOnlyList<AttendanceMarkItemRequest> Entries);

public interface IAttendanceService
{
    Task<AttendanceOptionsData> GetOptionsAsync(long userId, long? branchId);
    Task<IReadOnlyList<AttendanceSheetRow>> GetSheetAsync(long userId, long? actorBranchId, long? filterBranchId, long? filterBatchId, DateTime attendanceDate, string? search);
    Task<int> SaveBulkAsync(long userId, long? actorBranchId, AttendanceBulkSaveRequest request);
    Task<IReadOnlyList<AttendanceSummaryRow>> GetSummaryReportAsync(long userId, long? actorBranchId, long? filterBranchId, long? filterBatchId, DateTime fromDate, DateTime toDate, string? search);
}

public sealed class AttendanceService : IAttendanceService
{
    private readonly IAttendanceRepository _repository;

    public AttendanceService(IAttendanceRepository repository) => _repository = repository;

    public Task<AttendanceOptionsData> GetOptionsAsync(long userId, long? branchId) =>
        _repository.GetOptionsAsync(userId, branchId);

    public Task<IReadOnlyList<AttendanceSheetRow>> GetSheetAsync(
        long userId, long? actorBranchId, long? filterBranchId, long? filterBatchId, DateTime attendanceDate, string? search) =>
        _repository.GetSheetAsync(userId, actorBranchId, filterBranchId, filterBatchId, attendanceDate, search);

    public async Task<int> SaveBulkAsync(long userId, long? actorBranchId, AttendanceBulkSaveRequest request)
    {
        var saved = 0;
        foreach (var entry in request.Entries)
        {
            if (entry.StudentId <= 0) continue;
            await _repository.UpsertEntryAsync(
                userId, actorBranchId, entry.StudentId, request.AttendanceDate, entry.Status.Trim(), entry.Remarks);
            saved++;
        }
        return saved;
    }

    public Task<IReadOnlyList<AttendanceSummaryRow>> GetSummaryReportAsync(
        long userId, long? actorBranchId, long? filterBranchId, long? filterBatchId, DateTime fromDate, DateTime toDate, string? search) =>
        _repository.GetSummaryReportAsync(userId, actorBranchId, filterBranchId, filterBatchId, fromDate, toDate, search);
}
