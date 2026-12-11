using Dapper;
using System.Data;

namespace Gyanodaya.Data;

public sealed record AttendanceBranchOptionRow(long BranchId, string BranchName, string BranchCode);
public sealed record AttendanceBatchOptionRow(long BatchId, long? BranchId, long CourseId, string BatchName, string? CourseName, string? CourseCode);
public sealed record AttendanceOptionsData(
    IReadOnlyList<AttendanceBranchOptionRow> Branches,
    IReadOnlyList<AttendanceBatchOptionRow> Batches);

public sealed record AttendanceSheetRow(
    long StudentId, string AdmissionNumber, string? RegistrationNumber, string FullName, string? Phone,
    long BranchId, string BranchName, long? CourseId, string? CourseName, string? CourseCode,
    long? BatchId, string? BatchName, long? AttendanceId, string? Status, string? Remarks,
    DateTime? UpdatedAt, DateTime? MarkedAt,
    int TotalDays, int PresentDays, int AbsentDays, int LateDays, int LeaveDays);

public sealed record AttendanceSummaryRow(
    long StudentId, string AdmissionNumber, string? RegistrationNumber, string FullName,
    string BranchName, string? CourseName, string? CourseCode, string? BatchName,
    int TotalMarked, int PresentDays, int AbsentDays, int LateDays, int LeaveDays, decimal AttendancePercent);

public interface IAttendanceRepository
{
    Task<AttendanceOptionsData> GetOptionsAsync(long userId, long? branchId);
    Task<IReadOnlyList<AttendanceSheetRow>> GetSheetAsync(long userId, long? actorBranchId, long? filterBranchId, long? filterBatchId, DateTime attendanceDate, string? search);
    Task UpsertEntryAsync(long userId, long? actorBranchId, long studentId, DateTime attendanceDate, string status, string? remarks);
    Task<IReadOnlyList<AttendanceSummaryRow>> GetSummaryReportAsync(long userId, long? actorBranchId, long? filterBranchId, long? filterBatchId, DateTime fromDate, DateTime toDate, string? search);
}

public sealed class AttendanceRepository : IAttendanceRepository
{
    private readonly DapperContext _context;

    public AttendanceRepository(DapperContext context) => _context = context;

    public async Task<AttendanceOptionsData> GetOptionsAsync(long userId, long? branchId)
    {
        using var db = _context.CreateConnection();
        using var grid = await db.QueryMultipleAsync("dbo.sp_Attendance_GetOptions",
            new { UserId = userId, BranchId = branchId },
            commandType: CommandType.StoredProcedure);
        var branches = (await grid.ReadAsync<AttendanceBranchOptionRow>()).ToList();
        var batches = (await grid.ReadAsync<AttendanceBatchOptionRow>()).ToList();
        return new AttendanceOptionsData(branches, batches);
    }

    public async Task<IReadOnlyList<AttendanceSheetRow>> GetSheetAsync(
        long userId, long? actorBranchId, long? filterBranchId, long? filterBatchId, DateTime attendanceDate, string? search)
    {
        using var db = _context.CreateConnection();
        var rows = await db.QueryAsync<AttendanceSheetRow>("dbo.sp_Attendance_GetSheet",
            new
            {
                UserId = userId,
                ActorBranchId = actorBranchId,
                FilterBranchId = filterBranchId,
                FilterBatchId = filterBatchId,
                AttendanceDate = attendanceDate.Date,
                Search = search
            },
            commandType: CommandType.StoredProcedure);
        return rows.ToList();
    }

    public async Task UpsertEntryAsync(
        long userId, long? actorBranchId, long studentId, DateTime attendanceDate, string status, string? remarks)
    {
        using var db = _context.CreateConnection();
        await db.ExecuteAsync("dbo.sp_Attendance_UpsertEntry",
            new
            {
                UserId = userId,
                ActorBranchId = actorBranchId,
                StudentId = studentId,
                AttendanceDate = attendanceDate.Date,
                Status = status,
                Remarks = remarks
            },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<IReadOnlyList<AttendanceSummaryRow>> GetSummaryReportAsync(
        long userId, long? actorBranchId, long? filterBranchId, long? filterBatchId, DateTime fromDate, DateTime toDate, string? search)
    {
        using var db = _context.CreateConnection();
        var rows = await db.QueryAsync<AttendanceSummaryRow>("dbo.sp_Attendance_GetSummaryReport",
            new
            {
                UserId = userId,
                ActorBranchId = actorBranchId,
                FilterBranchId = filterBranchId,
                FilterBatchId = filterBatchId,
                FromDate = fromDate.Date,
                ToDate = toDate.Date,
                Search = search
            },
            commandType: CommandType.StoredProcedure);
        return rows.ToList();
    }
}
