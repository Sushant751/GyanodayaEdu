using Gyanodaya.Business;
using Gyanodaya.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Data.SqlClient;
using System.Security.Claims;

namespace Gyanodaya.API.Controllers;

[ApiController]
[Authorize]
[Route("api/v1/masters")]
public sealed class MastersController : ControllerBase
{
    private readonly IMasterDataService _masters;
    private readonly IRoleManagementService _authorization;
    private readonly IAuthRepository _auth;

    public MastersController(IMasterDataService masters, IRoleManagementService authorization, IAuthRepository auth)
    {
        _masters = masters;
        _authorization = authorization;
        _auth = auth;
    }

    [HttpGet("registration-options")]
    public async Task<IActionResult> GetRegistrationOptions()
    {
        var canRegistration = await CanAsync("/registration", "View")
            || await CanAsync("/registration", "Add")
            || await CanAsync("/masters", "View");
        if (!canRegistration) return Forbid();
        return Ok(await _masters.GetRegistrationOptionsAsync(CurrentUserId(), CurrentBranchId()));
    }

    [HttpGet]
    public async Task<IActionResult> GetAll()
    {
        if (!await CanAsync("/masters", "View")) return Forbid();
        return Ok(await _masters.GetAllAsync());
    }

    [HttpPost("genders")]
    public Task<IActionResult> CreateGender([FromBody] SimpleMasterUpsertRequest request) =>
        UpsertSimpleAsync("Add", request.Name, () => _masters.UpsertGenderAsync(null, request, CurrentUserId()), true);

    [HttpPut("genders/{id:long}")]
    public Task<IActionResult> UpdateGender(long id, [FromBody] SimpleMasterUpsertRequest request) =>
        UpsertSimpleAsync("Edit", request.Name, () => _masters.UpsertGenderAsync(id, request, CurrentUserId()), false);

    [HttpPost("categories")]
    public Task<IActionResult> CreateCategory([FromBody] SimpleMasterUpsertRequest request) =>
        UpsertSimpleAsync("Add", request.Name, () => _masters.UpsertCategoryAsync(null, request, CurrentUserId()), true);

    [HttpPut("categories/{id:long}")]
    public Task<IActionResult> UpdateCategory(long id, [FromBody] SimpleMasterUpsertRequest request) =>
        UpsertSimpleAsync("Edit", request.Name, () => _masters.UpsertCategoryAsync(id, request, CurrentUserId()), false);

    [HttpPost("learning-modes")]
    public Task<IActionResult> CreateLearningMode([FromBody] SimpleMasterUpsertRequest request) =>
        UpsertSimpleAsync("Add", request.Name, () => _masters.UpsertLearningModeAsync(null, request, CurrentUserId()), true);

    [HttpPut("learning-modes/{id:long}")]
    public Task<IActionResult> UpdateLearningMode(long id, [FromBody] SimpleMasterUpsertRequest request) =>
        UpsertSimpleAsync("Edit", request.Name, () => _masters.UpsertLearningModeAsync(id, request, CurrentUserId()), false);

    [HttpPost("register-under")]
    public Task<IActionResult> CreateRegisterUnder([FromBody] RegisterUnderUpsertRequest request) =>
        UpsertSimpleAsync("Add", request.DisplayName, () => _masters.UpsertRegisterUnderAsync(null, request, CurrentUserId()), true);

    [HttpPut("register-under/{id:long}")]
    public Task<IActionResult> UpdateRegisterUnder(long id, [FromBody] RegisterUnderUpsertRequest request) =>
        UpsertSimpleAsync("Edit", request.DisplayName, () => _masters.UpsertRegisterUnderAsync(id, request, CurrentUserId()), false);

    [HttpPost("courses")]
    public async Task<IActionResult> CreateCourse([FromBody] CourseUpsertRequest request)
    {
        if (!await CanAsync("/masters", "Add")) return Forbid();
        if (string.IsNullOrWhiteSpace(request.CourseName) || string.IsNullOrWhiteSpace(request.CourseCode))
            return BadRequest(new { message = "Course name and course code are required." });
        return await ExecuteUpsertAsync(() => _masters.UpsertCourseAsync(null, request, CurrentUserId()), true);
    }

    [HttpPut("courses/{id:long}")]
    public async Task<IActionResult> UpdateCourse(long id, [FromBody] CourseUpsertRequest request)
    {
        if (!await CanAsync("/masters", "Edit")) return Forbid();
        if (string.IsNullOrWhiteSpace(request.CourseName) || string.IsNullOrWhiteSpace(request.CourseCode))
            return BadRequest(new { message = "Course name and course code are required." });
        return await ExecuteUpsertAsync(() => _masters.UpsertCourseAsync(id, request, CurrentUserId()), false);
    }

    [HttpPost("branches")]
    public async Task<IActionResult> CreateBranch([FromBody] BranchUpsertRequest request)
    {
        if (!await CanAsync("/masters", "Add")) return Forbid();
        if (string.IsNullOrWhiteSpace(request.BranchName) || string.IsNullOrWhiteSpace(request.BranchCode))
            return BadRequest(new { message = "Branch name and branch code are required." });
        return await ExecuteUpsertAsync(() => _masters.UpsertBranchAsync(null, request, CurrentUserId()), true);
    }

    [HttpPut("branches/{id:long}")]
    public async Task<IActionResult> UpdateBranch(long id, [FromBody] BranchUpsertRequest request)
    {
        if (!await CanAsync("/masters", "Edit")) return Forbid();
        if (string.IsNullOrWhiteSpace(request.BranchName) || string.IsNullOrWhiteSpace(request.BranchCode))
            return BadRequest(new { message = "Branch name and branch code are required." });
        return await ExecuteUpsertAsync(() => _masters.UpsertBranchAsync(id, request, CurrentUserId()), false);
    }

    [HttpPost("countries")]
    public Task<IActionResult> CreateCountry([FromBody] CountryUpsertRequest request) =>
        UpsertSimpleAsync("Add", request.CountryName, () => _masters.UpsertCountryAsync(null, request, CurrentUserId()), true);

    [HttpPut("countries/{id:long}")]
    public Task<IActionResult> UpdateCountry(long id, [FromBody] CountryUpsertRequest request) =>
        UpsertSimpleAsync("Edit", request.CountryName, () => _masters.UpsertCountryAsync(id, request, CurrentUserId()), false);

    [HttpPost("states")]
    public async Task<IActionResult> CreateState([FromBody] StateUpsertRequest request)
    {
        if (!await CanAsync("/masters", "Add")) return Forbid();
        if (request.CountryId <= 0 || string.IsNullOrWhiteSpace(request.StateName))
            return BadRequest(new { message = "Country and state name are required." });
        return await ExecuteUpsertAsync(() => _masters.UpsertStateAsync(null, request, CurrentUserId()), true);
    }

    [HttpPut("states/{id:long}")]
    public async Task<IActionResult> UpdateState(long id, [FromBody] StateUpsertRequest request)
    {
        if (!await CanAsync("/masters", "Edit")) return Forbid();
        if (request.CountryId <= 0 || string.IsNullOrWhiteSpace(request.StateName))
            return BadRequest(new { message = "Country and state name are required." });
        return await ExecuteUpsertAsync(() => _masters.UpsertStateAsync(id, request, CurrentUserId()), false);
    }

    [HttpPost("districts")]
    public async Task<IActionResult> CreateDistrict([FromBody] DistrictUpsertRequest request)
    {
        if (!await CanAsync("/masters", "Add")) return Forbid();
        if (request.StateId <= 0 || string.IsNullOrWhiteSpace(request.DistrictName))
            return BadRequest(new { message = "State and district name are required." });
        return await ExecuteUpsertAsync(() => _masters.UpsertDistrictAsync(null, request, CurrentUserId()), true);
    }

    [HttpPut("districts/{id:long}")]
    public async Task<IActionResult> UpdateDistrict(long id, [FromBody] DistrictUpsertRequest request)
    {
        if (!await CanAsync("/masters", "Edit")) return Forbid();
        if (request.StateId <= 0 || string.IsNullOrWhiteSpace(request.DistrictName))
            return BadRequest(new { message = "State and district name are required." });
        return await ExecuteUpsertAsync(() => _masters.UpsertDistrictAsync(id, request, CurrentUserId()), false);
    }

    [HttpDelete("{entityType}/{id:long}")]
    public async Task<IActionResult> Delete(string entityType, long id)
    {
        if (!await CanAsync("/masters", "Delete")) return Forbid();
        try
        {
            await _masters.SoftDeleteAsync(entityType, id, CurrentUserId());
            return NoContent();
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return Conflict(new { message = ex.Message });
        }
    }

    private async Task<IActionResult> UpsertSimpleAsync(string permission, string name, Func<Task<long>> action, bool created)
    {
        if (!await CanAsync("/masters", permission)) return Forbid();
        if (string.IsNullOrWhiteSpace(name))
            return BadRequest(new { message = "Name is required." });
        return await ExecuteUpsertAsync(action, created);
    }

    private async Task<IActionResult> ExecuteUpsertAsync(Func<Task<long>> action, bool created)
    {
        try
        {
            var id = await action();
            return created ? StatusCode(StatusCodes.Status201Created, new { id }) : NoContent();
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return Conflict(new { message = ex.Message });
        }
    }

    [HttpGet("announcement")]
    public async Task<IActionResult> GetAnnouncement()
    {
        if (!await IsAdminOrSuperAsync()) return Forbid();
        return Ok(await _masters.GetSiteAnnouncementAsync());
    }

    [HttpPut("announcement")]
    public async Task<IActionResult> SaveAnnouncement([FromBody] SiteAnnouncementUpsertRequest request)
    {
        if (!await CanAsync("/masters", "Edit") || !await IsAdminOrSuperAsync())
            return Forbid();
        if (string.IsNullOrWhiteSpace(request.OffersText) && string.IsNullOrWhiteSpace(request.NotificationsText))
            return BadRequest(new { message = "Enter at least one Offers or Notifications text." });
        return Ok(await _masters.UpsertSiteAnnouncementAsync(request, CurrentUserId()));
    }

    private async Task<bool> IsAdminOrSuperAsync()
    {
        var roles = await _auth.GetUserRolesAsync(CurrentUserId());
        return roles.Any(r =>
            r.RoleName.Equals("Super Admin", StringComparison.OrdinalIgnoreCase) ||
            r.RoleName.Equals("Admin", StringComparison.OrdinalIgnoreCase));
    }

    private Task<bool> CanAsync(string routePath, string permission) =>
        _authorization.HasPermissionAsync(CurrentUserId(), CurrentBranchId(), routePath, permission);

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
