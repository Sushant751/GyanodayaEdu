using Gyanodaya.Business;
using Gyanodaya.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Data.SqlClient;
using System.Security.Claims;

namespace Gyanodaya.API.Controllers;

[ApiController]
[Authorize]
[Route("api/v1/roles")]
public sealed class RolesController : ControllerBase
{
    private readonly IRoleManagementService _roles;

    public RolesController(IRoleManagementService roles) => _roles = roles;

    [HttpGet]
    public async Task<IActionResult> GetAll()
    {
        if (!await CanAsync("View")) return Forbid();
        return Ok(await _roles.GetAllAsync());
    }

    [HttpGet("catalog")]
    public async Task<IActionResult> GetCatalog()
    {
        if (!await IsSuperAdminAllowedAsync("View")) return Forbid();
        return Ok(await _roles.GetCatalogAsync());
    }

    [HttpPost]
    public async Task<IActionResult> Create([FromBody] RoleUpsertRequest request)
    {
        if (!await IsSuperAdminAllowedAsync("Add")) return Forbid();
        if (string.IsNullOrWhiteSpace(request.RoleName) || request.RoleName.Trim().Length > 100)
            return BadRequest(new { message = "Role name is required and must be 100 characters or fewer." });
        try
        {
            var id = await _roles.CreateAsync(request, CurrentUserId());
            return StatusCode(StatusCodes.Status201Created, new { roleId = id });
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return Conflict(new { message = ex.Message });
        }
    }

    [HttpPut("{roleId:long}")]
    public async Task<IActionResult> Update(long roleId, [FromBody] RoleUpsertRequest request)
    {
        if (!await IsSuperAdminAllowedAsync("Edit")) return Forbid();
        if (string.IsNullOrWhiteSpace(request.RoleName) || request.RoleName.Trim().Length > 100)
            return BadRequest(new { message = "Role name is required and must be 100 characters or fewer." });
        try
        {
            if (!await _roles.UpdateAsync(roleId, request, CurrentUserId()))
                return NotFound();
            return NoContent();
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return BadRequest(new { message = ex.Message });
        }
    }

    [HttpDelete("{roleId:long}")]
    public async Task<IActionResult> Delete(long roleId)
    {
        if (!await IsSuperAdminAllowedAsync("Delete")) return Forbid();
        try
        {
            if (!await _roles.DeleteAsync(roleId, CurrentUserId()))
                return Conflict(new { message = "Role is in use, is a system role, or does not exist." });
            return NoContent();
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return Conflict(new { message = ex.Message });
        }
    }

    [HttpGet("{roleId:long}/permissions")]
    public async Task<IActionResult> GetRolePermissions(long roleId)
    {
        if (!await IsSuperAdminAllowedAsync("View")) return Forbid();
        try
        {
            return Ok(await _roles.GetRolePagePermissionsAsync(roleId));
        }
        catch (SqlException ex) when (ex.Number == 50002)
        {
            return NotFound(new { message = ex.Message });
        }
    }

    [HttpPut("{roleId:long}/permissions")]
    public async Task<IActionResult> SaveRolePermissions(long roleId, [FromBody] IReadOnlyList<RolePagePermissionInput> items)
    {
        if (!await IsSuperAdminAllowedAsync("Edit")) return Forbid();
        try
        {
            await _roles.SaveRolePagePermissionsAsync(roleId, items, CurrentUserId());
            return NoContent();
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return BadRequest(new { message = ex.Message });
        }
    }

    [HttpGet("users")]
    public async Task<IActionResult> GetUsers()
    {
        if (!await IsSuperAdminAllowedAsync("View")) return Forbid();
        return Ok(await _roles.GetUsersAsync());
    }

    [HttpPost("users")]
    public async Task<IActionResult> CreateUser([FromBody] CreateRbacUserRequest request)
    {
        if (!await IsSuperAdminAllowedAsync("Add")) return Forbid();
        if (string.IsNullOrWhiteSpace(request.FullName) || request.FullName.Trim().Length > 150)
            return BadRequest(new { message = "Full name is required (max 150 characters)." });
        if (string.IsNullOrWhiteSpace(request.UserName) || request.UserName.Trim().Length > 100)
            return BadRequest(new { message = "Username is required (max 100 characters)." });
        if (string.IsNullOrWhiteSpace(request.Password) || request.Password.Length < 8)
            return BadRequest(new { message = "Password must be at least 8 characters." });

        try
        {
            var userId = await _roles.CreateUserAsync(request, CurrentUserId());
            return StatusCode(StatusCodes.Status201Created, new { userId });
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return Conflict(new { message = ex.Message });
        }
    }

    [HttpPut("users/{userId:long}/roles")]
    public async Task<IActionResult> AssignUserRoles(long userId, [FromBody] AssignUserRolesRequest request)
    {
        if (!await IsSuperAdminAllowedAsync("Edit")) return Forbid();
        try
        {
            await _roles.AssignUserRolesAsync(userId, request.RoleIds ?? Array.Empty<long>(), CurrentUserId());
            return NoContent();
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return BadRequest(new { message = ex.Message });
        }
    }

    [HttpGet("users/{userId:long}/page-access")]
    public async Task<IActionResult> GetUserPageAccess(long userId)
    {
        if (!await IsSuperAdminAllowedAsync("View")) return Forbid();
        try
        {
            return Ok(await _roles.GetUserPageAccessAsync(userId));
        }
        catch (SqlException ex) when (ex.Number == 50007)
        {
            return NotFound(new { message = ex.Message });
        }
    }

    [HttpPut("users/{userId:long}/page-access")]
    public async Task<IActionResult> SaveUserPageAccess(long userId, [FromBody] IReadOnlyList<UserPageOverrideInput> items)
    {
        if (!await IsSuperAdminAllowedAsync("Edit")) return Forbid();
        try
        {
            await _roles.SaveUserPageOverridesAsync(userId, items, CurrentUserId());
            return NoContent();
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return BadRequest(new { message = ex.Message });
        }
    }

    [HttpPost("users/{userId:long}/unlock")]
    public async Task<IActionResult> UnlockUser(long userId)
    {
        if (!await IsSuperAdminAllowedAsync("Edit")) return Forbid();
        try
        {
            await _roles.UnlockUserAsync(userId, CurrentUserId());
            return NoContent();
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return NotFound(new { message = ex.Message });
        }
    }

    private async Task<bool> IsSuperAdminAllowedAsync(string permission)
    {
        var userId = CurrentUserId();
        if (!await _roles.IsSuperAdminAsync(userId))
            return false;
        return await CanAsync(permission);
    }

    private async Task<bool> CanAsync(string permission)
    {
        var userId = CurrentUserId();
        var branchClaim = User.FindFirstValue("branch_id");
        long? branchId = long.TryParse(branchClaim, out var parsedBranch) ? parsedBranch : null;
        return await _roles.HasPermissionAsync(userId, branchId, "/admin/roles", permission);
    }

    private long CurrentUserId()
    {
        var value = User.FindFirstValue("sub") ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return long.TryParse(value, out var userId)
            ? userId
            : throw new UnauthorizedAccessException("Authenticated user identifier is missing.");
    }
}
