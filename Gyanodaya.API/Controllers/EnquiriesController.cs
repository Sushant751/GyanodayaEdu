using Gyanodaya.Business;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Data.SqlClient;
using System.Security.Claims;
using System.Text.RegularExpressions;

namespace Gyanodaya.API.Controllers;

[ApiController]
[Authorize]
[Route("api/v1/enquiries")]
public sealed class EnquiriesController : ControllerBase
{
    private static readonly HashSet<string> AllowedStatuses = new(StringComparer.OrdinalIgnoreCase)
    {
        "Enquiry", "Follow Up", "Pending", "Converted", "Closed"
    };

    private readonly IEnquiryService _enquiries;
    private readonly IAcademyReadService _academy;
    private readonly IRoleManagementService _authorization;

    public EnquiriesController(
        IEnquiryService enquiries,
        IAcademyReadService academy,
        IRoleManagementService authorization)
    {
        _enquiries = enquiries;
        _academy = academy;
        _authorization = authorization;
    }

    [HttpGet]
    public async Task<IActionResult> GetAll([FromQuery] string? search = null)
    {
        if (!await CanAsync("View")) return Forbid();
        return Ok(await _enquiries.GetAllAsync(CurrentUserId(), CurrentBranchId(), search));
    }

    [HttpGet("paged")]
    public async Task<IActionResult> GetPaged(
        [FromQuery] string? search = null,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 10)
    {
        if (!await CanAsync("View")) return Forbid();
        return Ok(await _enquiries.GetPagedAsync(CurrentUserId(), CurrentBranchId(), search, page, pageSize));
    }

    [HttpGet("courses")]
    public async Task<IActionResult> GetCourses()
    {
        if (!await CanAsync("View")) return Forbid();
        return Ok(await _academy.GetRegistrationCoursesAsync(CurrentUserId(), CurrentBranchId()));
    }

    [HttpPost]
    public async Task<IActionResult> Create([FromBody] EnquiryUpsertRequest request)
    {
        if (!await CanAsync("Add")) return Forbid();
        var error = Validate(request, checkStatus: false);
        if (error is not null) return BadRequest(new { message = error });

        var userId = CurrentUserId();
        var isSuperAdmin = await _authorization.IsSuperAdminAsync(userId);
        var branchId = isSuperAdmin && request.BranchId is > 0 ? request.BranchId : CurrentBranchId();

        try
        {
            var id = await _enquiries.CreateAsync(request, branchId, userId);
            return StatusCode(StatusCodes.Status201Created, new { enquiryId = id });
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return Conflict(new { message = ex.Message });
        }
    }

    [HttpPut("{enquiryId:long}")]
    public async Task<IActionResult> Update(long enquiryId, [FromBody] EnquiryUpsertRequest request)
    {
        if (!await CanAsync("Edit")) return Forbid();
        var error = Validate(request, checkStatus: true);
        if (error is not null) return BadRequest(new { message = error });

        try
        {
            if (!await _enquiries.UpdateAsync(enquiryId, request, CurrentUserId()))
                return NotFound();
            return NoContent();
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return Conflict(new { message = ex.Message });
        }
    }

    [HttpDelete("{enquiryId:long}")]
    public async Task<IActionResult> Delete(long enquiryId)
    {
        if (!await CanAsync("Delete")) return Forbid();
        if (!await _enquiries.DeleteAsync(enquiryId, CurrentUserId()))
            return NotFound();
        return NoContent();
    }

    private static string? Validate(EnquiryUpsertRequest request, bool checkStatus)
    {
        if (string.IsNullOrWhiteSpace(request.StudentName) || request.CourseId <= 0 ||
            string.IsNullOrWhiteSpace(request.MobileNumber) || string.IsNullOrWhiteSpace(request.Email) ||
            string.IsNullOrWhiteSpace(request.Address) || string.IsNullOrWhiteSpace(request.Remarks))
            return "Complete all required enquiry fields.";
        if (request.StudentName.Trim().Length > 150)
            return "Student name must be 150 characters or fewer.";
        if (!Regex.IsMatch(request.MobileNumber.Trim(), @"^\+?\d{10,15}$"))
            return "Enter a valid mobile number (10 to 15 digits).";
        if (!string.IsNullOrWhiteSpace(request.AlternativeMobileNumber) &&
            !Regex.IsMatch(request.AlternativeMobileNumber.Trim(), @"^\+?\d{10,15}$"))
            return "Enter a valid alternative mobile number (10 to 15 digits).";
        if (request.Address.Trim().Length > 500 || request.Remarks.Trim().Length > 1000)
            return "Address or remarks exceeds maximum length.";
        if (checkStatus && !string.IsNullOrWhiteSpace(request.Status) && !AllowedStatuses.Contains(request.Status.Trim()))
            return "Select a valid enquiry status.";
        return null;
    }

    private async Task<bool> CanAsync(string permission)
    {
        var userId = CurrentUserId();
        var branchId = CurrentBranchId();
        return await _authorization.HasPermissionAsync(userId, branchId, "/enquiries", permission)
            || await _authorization.HasPermissionAsync(userId, branchId, "/enquiries/view", permission);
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
