using Gyanodaya.Business;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Data.SqlClient;
using System.Security.Claims;

namespace Gyanodaya.API.Controllers;

[ApiController]
[Authorize]
[Route("api/v1/attendance")]
public sealed class AttendanceController : ControllerBase
{
    private readonly IAttendanceService _attendance;
    private readonly IRoleManagementService _authorization;

    public AttendanceController(IAttendanceService attendance, IRoleManagementService authorization)
    {
        _attendance = attendance;
        _authorization = authorization;
    }

    [HttpGet("options")]
    public async Task<IActionResult> GetOptions()
    {
        if (!await HasAccessAsync("View")) return Forbid();
        return Ok(await _attendance.GetOptionsAsync(CurrentUserId(), CurrentBranchId()));
    }

    [HttpGet("sheet")]
    public async Task<IActionResult> GetSheet(
        [FromQuery] long? branchId = null,
        [FromQuery] long? batchId = null,
        [FromQuery] DateTime? date = null,
        [FromQuery] string? search = null)
    {
        if (!await HasAccessAsync("View")) return Forbid();
        var targetDate = (date ?? DateTime.Today).Date;
        var rows = await _attendance.GetSheetAsync(CurrentUserId(), CurrentBranchId(), branchId, batchId, targetDate, search);
        return Ok(new { attendanceDate = targetDate.ToString("yyyy-MM-dd"), items = rows });
    }

    [HttpPost("mark")]
    public async Task<IActionResult> SaveBulk([FromBody] AttendanceBulkSaveRequest request)
    {
        if (!await HasAccessAsync("Add") && !await HasAccessAsync("Edit")) return Forbid();
        if (request.Entries is null || request.Entries.Count == 0)
            return BadRequest(new { message = "Select at least one student to mark attendance." });

        try
        {
            var count = await _attendance.SaveBulkAsync(CurrentUserId(), CurrentBranchId(), request);
            return Ok(new { savedCount = count, message = $"Attendance saved for {count} student(s)." });
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return BadRequest(new { message = ex.Message });
        }
    }

    [HttpGet("summary")]
    public async Task<IActionResult> GetSummary(
        [FromQuery] long? branchId = null,
        [FromQuery] long? batchId = null,
        [FromQuery] DateTime? fromDate = null,
        [FromQuery] DateTime? toDate = null,
        [FromQuery] string? search = null)
    {
        if (!await HasAccessAsync("View")) return Forbid();
        var end = (toDate ?? DateTime.Today).Date;
        var start = (fromDate ?? end.AddDays(-30)).Date;
        if (start > end) (start, end) = (end, start);
        var rows = await _attendance.GetSummaryReportAsync(CurrentUserId(), CurrentBranchId(), branchId, batchId, start, end, search);
        return Ok(new { fromDate = start.ToString("yyyy-MM-dd"), toDate = end.ToString("yyyy-MM-dd"), items = rows });
    }

    private async Task<bool> HasAccessAsync(string action)
    {
        if (string.Equals(User.FindFirstValue("account_type"), "student", StringComparison.OrdinalIgnoreCase))
            return false;
        return await _authorization.HasPermissionAsync(CurrentUserId(), CurrentBranchId(), "/attendance", action);
    }

    private long CurrentUserId()
    {
        var value = User.FindFirstValue("sub") ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return long.TryParse(value, out var userId)
            ? userId
            : throw new UnauthorizedAccessException("Authenticated user identifier is missing.");
    }

    private long? CurrentBranchId() =>
        long.TryParse(User.FindFirstValue("branch_id"), out var branchId) ? branchId : null;
}
