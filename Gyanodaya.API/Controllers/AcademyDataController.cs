using Gyanodaya.Business;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Security.Claims;

namespace Gyanodaya.API.Controllers;

[ApiController]
[Authorize]
[Route("api/v1")]
public sealed class AcademyDataController : ControllerBase
{
    private readonly IAcademyReadService _academy;
    private readonly IRoleManagementService _authorization;

    public AcademyDataController(IAcademyReadService academy, IRoleManagementService authorization)
    {
        _academy = academy;
        _authorization = authorization;
    }

    [HttpGet("dashboard/summary")]
    public async Task<IActionResult> GetDashboardSummary()
    {
        if (!await CanAsync("/dashboard")) return Forbid();
        return Ok(await _academy.GetDashboardSummaryAsync(CurrentUserId(), CurrentBranchId()));
    }

    [HttpGet("dashboard/analytics")]
    public async Task<IActionResult> GetDashboardAnalytics([FromQuery] int? year = null)
    {
        if (!await CanAsync("/dashboard")) return Forbid();
        if (year is < 2000 or > 2100)
            return BadRequest(new { message = "Select a valid year." });
        return Ok(await _academy.GetDashboardAnalyticsAsync(CurrentUserId(), CurrentBranchId(), year));
    }

    [HttpGet("students")]
    public async Task<IActionResult> GetStudents(
        [FromQuery] string? search = null,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 10)
    {
        if (!await CanAsync("/students")) return Forbid();
        if (page < 1) page = 1;
        if (pageSize < 1 || pageSize > 100) pageSize = 10;
        return Ok(await _academy.GetStudentsPagedAsync(CurrentUserId(), CurrentBranchId(), search, page, pageSize));
    }

    [HttpGet("students/export")]
    public async Task<IActionResult> ExportStudents([FromQuery] string? search = null)
    {
        if (!await CanAsync("/students")) return Forbid();
        return Ok(await _academy.GetStudentsForExportAsync(CurrentUserId(), CurrentBranchId(), search));
    }

    [HttpGet("students/{studentId:long}/admission-form")]
    public async Task<IActionResult> GetAdmissionForm(long studentId)
    {
        if (!await CanAsync("/students")) return Forbid();
        var form = await _academy.GetStudentAdmissionFormAsync(studentId, CurrentUserId(), CurrentBranchId());
        if (form is null) return NotFound(new { message = "Student registration record not found." });
        return Ok(form);
    }

    [HttpGet("courses/available")]
    public async Task<IActionResult> GetRegistrationCourses()
    {
        if (!await CanAsync("/registration", "Add")) return Forbid();
        return Ok(await _academy.GetRegistrationCoursesAsync(CurrentUserId(), CurrentBranchId()));
    }

    [HttpGet("courses/{courseId:long}/batches")]
    public async Task<IActionResult> GetBatches(long courseId)
    {
        if (!await CanAsync("/registration", "Add")) return Forbid();
        return Ok(await _academy.GetBatchesAsync(courseId, CurrentUserId(), CurrentBranchId()));
    }

    [HttpGet("admissions")]
    public async Task<IActionResult> GetAdmissions([FromQuery] int take = 50)
    {
        if (!await CanAsync("/admissions") && !await CanAsync("/dashboard")) return Forbid();
        if (take < 1 || take > 100)
            return BadRequest(new { message = "Take must be between 1 and 100." });
        return Ok(await _academy.GetAdmissionsAsync(CurrentUserId(), CurrentBranchId(), take));
    }

    private async Task<bool> CanAsync(string routePath, string permission = "View") =>
        await _authorization.HasPermissionAsync(CurrentUserId(), CurrentBranchId(), routePath, permission);

    private long CurrentUserId()
    {
        var value = User.FindFirstValue("sub") ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return long.TryParse(value, out var userId)
            ? userId
            : throw new UnauthorizedAccessException("Authenticated user identifier is missing.");
    }

    private long? CurrentBranchId()
    {
        var value = User.FindFirstValue("branch_id");
        return long.TryParse(value, out var branchId) ? branchId : null;
    }
}
