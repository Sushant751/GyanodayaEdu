using Dapper;
using System.Data;

namespace Gyanodaya.Data;

public sealed record EnquiryRow(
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

public sealed record PagedEnquiriesResult(IReadOnlyList<EnquiryRow> Items, long TotalCount, int Page, int PageSize);

public interface IEnquiryRepository
{
    Task<IReadOnlyList<EnquiryRow>> GetAllAsync(long userId, long? branchId, string? search);
    Task<PagedEnquiriesResult> GetPagedAsync(long userId, long? branchId, string? search, int page, int pageSize);
    Task<long> CreateAsync(long? branchId, long courseId, string studentName, string mobileNumber,
        string? alternativeMobileNumber, string email, string address, string remarks, long actorUserId);
    Task<bool> UpdateAsync(long enquiryId, long courseId, string studentName, string mobileNumber,
        string? alternativeMobileNumber, string email, string address, string remarks, string status, long actorUserId);
    Task<bool> DeleteAsync(long enquiryId, long actorUserId);
}

public sealed class EnquiryRepository : IEnquiryRepository
{
    private readonly DapperContext _context;

    public EnquiryRepository(DapperContext context) => _context = context;

    public async Task<IReadOnlyList<EnquiryRow>> GetAllAsync(long userId, long? branchId, string? search)
    {
        using var db = _context.CreateConnection();
        var rows = await db.QueryAsync<EnquiryRow>("dbo.sp_Enquiry_GetAll",
            new { UserId = userId, BranchId = branchId, Search = search },
            commandType: CommandType.StoredProcedure);
        return rows.ToList();
    }

    public async Task<PagedEnquiriesResult> GetPagedAsync(long userId, long? branchId, string? search, int page, int pageSize)
    {
        using var db = _context.CreateConnection();
        using var grid = await db.QueryMultipleAsync("dbo.sp_Enquiry_GetPaged",
            new { UserId = userId, BranchId = branchId, Search = search, Page = page, PageSize = pageSize },
            commandType: CommandType.StoredProcedure);
        var totalCount = await grid.ReadSingleAsync<long>();
        var items = (await grid.ReadAsync<EnquiryRow>()).ToList();
        return new PagedEnquiriesResult(items, totalCount, page, pageSize);
    }

    public async Task<long> CreateAsync(long? branchId, long courseId, string studentName, string mobileNumber,
        string? alternativeMobileNumber, string email, string address, string remarks, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<long>("dbo.sp_Enquiry_Create",
            new
            {
                BranchId = branchId,
                CourseId = courseId,
                StudentName = studentName,
                MobileNumber = mobileNumber,
                AlternativeMobileNumber = alternativeMobileNumber,
                Email = email,
                Address = address,
                Remarks = remarks,
                ActorUserId = actorUserId
            },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<bool> UpdateAsync(long enquiryId, long courseId, string studentName, string mobileNumber,
        string? alternativeMobileNumber, string email, string address, string remarks, string status, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<bool>("dbo.sp_Enquiry_Update",
            new
            {
                EnquiryId = enquiryId,
                CourseId = courseId,
                StudentName = studentName,
                MobileNumber = mobileNumber,
                AlternativeMobileNumber = alternativeMobileNumber,
                Email = email,
                Address = address,
                Remarks = remarks,
                Status = status,
                ActorUserId = actorUserId
            },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<bool> DeleteAsync(long enquiryId, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<bool>("dbo.sp_Enquiry_Delete",
            new { EnquiryId = enquiryId, ActorUserId = actorUserId },
            commandType: CommandType.StoredProcedure);
    }
}
