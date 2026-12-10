using Gyanodaya.Business;
using Gyanodaya.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Data.SqlClient;
using System.Security.Claims;

namespace Gyanodaya.API.Controllers;

public sealed record SetUserActiveRequest(bool IsActive);

public sealed class CreateFranchiseForm
{
    public string FullName { get; set; } = "";
    public string UserName { get; set; } = "";
    public string? Email { get; set; }
    public string Password { get; set; } = "";
    public string BranchName { get; set; } = "";
    public string BranchCode { get; set; } = "";
    public string? BranchAddress { get; set; }
    public string? BranchCity { get; set; }
    public string? BranchPhone { get; set; }
    public string? BranchEmail { get; set; }
    public List<long>? RoleIds { get; set; }
    public IFormFile? DocumentationPdf { get; set; }
}

[ApiController]
[Authorize]
[Route("api/v1/users")]
public sealed class UsersController : ControllerBase
{
    private static readonly HashSet<string> PrivilegedRoles = new(StringComparer.OrdinalIgnoreCase)
    {
        "Super Admin", "Admin", "Franchise Owner"
    };

    private readonly IRoleManagementService _roles;
    private readonly IAuthRepository _auth;

    public UsersController(IRoleManagementService roles, IAuthRepository auth)
    {
        _roles = roles;
        _auth = auth;
    }

    [HttpGet("context")]
    public async Task<IActionResult> GetContext()
    {
        if (!await CanAsync("View")) return Forbid();
        var tier = await ResolveActorTierAsync();
        if (tier is null) return Forbid();

        var allRoles = (await _roles.GetAllAsync()).Where(r => r.IsActive).ToList();
        var allowedRoles = FilterAllowedRoles(tier, allRoles);
        var catalog = await _roles.GetCatalogAsync();
        var branchId = CurrentBranchId();
        var branches = tier == "FranchiseOwner" && branchId.HasValue
            ? catalog.Branches.Where(b => b.BranchId == branchId.Value).ToList()
            : catalog.Branches;

        var allUsers = await _roles.GetUsersAsync();
        var visibleUsers = FilterVisibleUsers(tier, branchId, allUsers, allRoles);

        return Ok(new
        {
            actorTier = tier,
            allowedRoles,
            branches,
            users = visibleUsers
        });
    }

    [HttpPost]
    public async Task<IActionResult> CreateUser([FromBody] CreateRbacUserRequest request)
    {
        if (!await CanAsync("Add")) return Forbid();
        var tier = await ResolveActorTierAsync();
        if (tier is null) return Forbid();

        if (string.IsNullOrWhiteSpace(request.FullName) || request.FullName.Trim().Length > 150)
            return BadRequest(new { message = "Full name is required (max 150 characters)." });
        if (string.IsNullOrWhiteSpace(request.UserName) || request.UserName.Trim().Length > 100)
            return BadRequest(new { message = "Username is required (max 100 characters)." });
        if (string.IsNullOrWhiteSpace(request.Password) || request.Password.Length < 8)
            return BadRequest(new { message = "Password must be at least 8 characters." });
        if (request.RoleIds is null || request.RoleIds.Count == 0)
            return BadRequest(new { message = "Select at least one role." });

        var allRoles = (await _roles.GetAllAsync()).Where(r => r.IsActive).ToList();
        var allowedRoleIds = FilterAllowedRoles(tier, allRoles).Select(r => r.RoleId).ToHashSet();
        if (request.RoleIds.Any(id => !allowedRoleIds.Contains(id)))
            return StatusCode(StatusCodes.Status403Forbidden, new
            {
                message = tier == "Admin"
                    ? "Admin can only add Franchise Owner accounts."
                    : "Franchise Owner can only add staff accounts (not Admin, Super Admin, or Franchise Owner)."
            });

        var branchId = request.BranchId;
        if (tier == "FranchiseOwner")
        {
            var callerBranch = CurrentBranchId();
            if (!callerBranch.HasValue)
                return BadRequest(new { message = "Franchise Owner must be assigned to a branch before adding staff." });
            branchId = callerBranch.Value;
        }

        try
        {
            var scopedRequest = request with { BranchId = branchId };
            var userId = await _roles.CreateUserAsync(scopedRequest, CurrentUserId());
            return StatusCode(StatusCodes.Status201Created, new { userId });
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return Conflict(new { message = ex.Message });
        }
    }

    [HttpPost("franchise")]
    [RequestSizeLimit(12_000_000)]
    public async Task<IActionResult> CreateFranchiseWithBranch([FromForm] CreateFranchiseForm form)
    {
        if (!await CanAsync("Add")) return Forbid();
        var tier = await ResolveActorTierAsync();
        if (tier is not ("SuperAdmin" or "Admin"))
            return StatusCode(StatusCodes.Status403Forbidden, new { message = "Only Super Admin or Admin can add a new franchisee & branch." });

        if (string.IsNullOrWhiteSpace(form.FullName) || form.FullName.Trim().Length > 150)
            return BadRequest(new { message = "Franchisee owner full name is required (max 150 characters)." });
        if (string.IsNullOrWhiteSpace(form.UserName) || form.UserName.Trim().Length > 100)
            return BadRequest(new { message = "Franchisee username is required (max 100 characters)." });
        if (string.IsNullOrWhiteSpace(form.Password) || form.Password.Length < 8)
            return BadRequest(new { message = "Password must be at least 8 characters." });
        if (string.IsNullOrWhiteSpace(form.BranchName) || form.BranchName.Trim().Length > 150)
            return BadRequest(new { message = "New branch / center name is required (max 150 characters)." });
        if (string.IsNullOrWhiteSpace(form.BranchCode) || form.BranchCode.Trim().Length > 30)
            return BadRequest(new { message = "New branch code is required (max 30 characters)." });

        var allRoles = (await _roles.GetAllAsync()).Where(r => r.IsActive).ToList();
        var franchiseRole = allRoles.FirstOrDefault(r => r.RoleName.Equals("Franchise Owner", StringComparison.OrdinalIgnoreCase));
        if (franchiseRole is null)
            return BadRequest(new { message = "Franchise Owner role is not configured." });

        var requestedRoleIds = form.RoleIds is { Count: > 0 }
            ? form.RoleIds.Distinct().ToList()
            : [franchiseRole.RoleId];

        var allowedRoleIds = FilterAllowedRoles(tier, allRoles).Select(r => r.RoleId).ToHashSet();
        if (requestedRoleIds.Any(id => !allowedRoleIds.Contains(id)))
            return StatusCode(StatusCodes.Status403Forbidden, new { message = "One or more selected roles are not permitted." });
        if (!requestedRoleIds.Contains(franchiseRole.RoleId))
            return BadRequest(new { message = "Franchisee accounts must include the Franchise Owner role." });

        const long maxPdfBytes = 10_000_000;
        if (form.DocumentationPdf is null || form.DocumentationPdf.Length == 0)
            return BadRequest(new { message = "Upload all franchise documentation merged into a single PDF file." });
        if (form.DocumentationPdf.Length > maxPdfBytes)
            return BadRequest(new { message = "Documentation PDF exceeds the 10 MB upload limit." });

        var isPdfMime = form.DocumentationPdf.ContentType.Equals("application/pdf", StringComparison.OrdinalIgnoreCase);
        var isPdfExt = Path.GetExtension(form.DocumentationPdf.FileName).Equals(".pdf", StringComparison.OrdinalIgnoreCase);
        if (!isPdfMime && !isPdfExt)
            return BadRequest(new { message = "Only a single consolidated PDF (.pdf) file is allowed for franchise documentation." });

        byte[] pdfBytes;
        await using (var stream = form.DocumentationPdf.OpenReadStream())
        {
            using var buffer = new MemoryStream();
            await stream.CopyToAsync(buffer);
            pdfBytes = buffer.ToArray();
        }

        if (pdfBytes.Length < 5 || pdfBytes[0] != 0x25 || pdfBytes[1] != 0x50 || pdfBytes[2] != 0x44 || pdfBytes[3] != 0x46 || pdfBytes[4] != 0x2D)
            return BadRequest(new { message = "Uploaded file is not a valid PDF document." });

        try
        {
            var created = await _roles.CreateFranchiseUserWithBranchAsync(
                new CreateFranchiseWithBranchRequest(
                    form.FullName,
                    form.UserName,
                    form.Email,
                    form.Password,
                    true,
                    requestedRoleIds,
                    form.BranchName,
                    form.BranchCode,
                    form.BranchAddress,
                    form.BranchCity,
                    form.BranchPhone,
                    form.BranchEmail,
                    Path.GetFileName(form.DocumentationPdf.FileName),
                    "application/pdf",
                    pdfBytes),
                CurrentUserId());

            return StatusCode(StatusCodes.Status201Created, created);
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return Conflict(new { message = ex.Message });
        }
    }

    [HttpGet("franchise-document/{branchId:long}")]
    public async Task<IActionResult> GetFranchiseDocument(long branchId)
    {
        if (!await CanAsync("View")) return Forbid();
        var tier = await ResolveActorTierAsync();
        if (tier is null) return Forbid();

        var doc = await _roles.GetFranchiseDocumentByBranchIdAsync(branchId);
        if (doc is null)
            return NotFound(new { message = "No franchise documentation PDF found for this branch." });

        if (tier == "FranchiseOwner" && CurrentBranchId() != branchId && doc.OwnerUserId != CurrentUserId())
            return Forbid();

        var safeName = string.IsNullOrWhiteSpace(doc.DocumentFileName) ? $"{doc.FranchiseCode}-docs.pdf" : Path.GetFileName(doc.DocumentFileName);
        Response.Headers.ContentDisposition = $"inline; filename=\"{safeName.Replace("\"", "")}\"";
        return File(doc.DocumentData, "application/pdf");
    }

    [HttpPut("{userId:long}/roles")]
    public async Task<IActionResult> AssignRoles(long userId, [FromBody] AssignUserRolesRequest request)
    {
        if (!await CanAsync("Edit")) return Forbid();
        var tier = await ResolveActorTierAsync();
        if (tier is null) return Forbid();
        if (request.RoleIds is null || request.RoleIds.Count == 0)
            return BadRequest(new { message = "Select at least one role." });

        var allRoles = (await _roles.GetAllAsync()).Where(r => r.IsActive).ToList();
        var allowedRoleIds = FilterAllowedRoles(tier, allRoles).Select(r => r.RoleId).ToHashSet();
        if (request.RoleIds.Any(id => !allowedRoleIds.Contains(id)))
            return StatusCode(StatusCodes.Status403Forbidden, new { message = "You are not permitted to assign one or more selected roles." });

        var allUsers = await _roles.GetUsersAsync();
        var visibleUsers = FilterVisibleUsers(tier, CurrentBranchId(), allUsers, allRoles);
        if (!visibleUsers.Any(u => u.UserId == userId))
            return Forbid();

        try
        {
            await _roles.AssignUserRolesAsync(userId, request.RoleIds, CurrentUserId());
            return NoContent();
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return BadRequest(new { message = ex.Message });
        }
    }

    [HttpPut("{userId:long}/status")]
    public async Task<IActionResult> SetActive(long userId, [FromBody] SetUserActiveRequest request)
    {
        if (!await CanAsync("Edit")) return Forbid();
        var tier = await ResolveActorTierAsync();
        if (tier is null) return Forbid();

        var allRoles = (await _roles.GetAllAsync()).ToList();
        var allUsers = await _roles.GetUsersAsync();
        var visibleUsers = FilterVisibleUsers(tier, CurrentBranchId(), allUsers, allRoles);
        if (!visibleUsers.Any(u => u.UserId == userId))
            return Forbid();

        try
        {
            await _roles.SetUserActiveAsync(userId, request.IsActive, CurrentUserId());
            return NoContent();
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return BadRequest(new { message = ex.Message });
        }
    }

    [HttpPost("{userId:long}/unlock")]
    public async Task<IActionResult> UnlockUser(long userId)
    {
        if (!await CanAsync("Edit")) return Forbid();
        var tier = await ResolveActorTierAsync();
        if (tier is null) return Forbid();

        var allRoles = (await _roles.GetAllAsync()).ToList();
        var allUsers = await _roles.GetUsersAsync();
        var visibleUsers = FilterVisibleUsers(tier, CurrentBranchId(), allUsers, allRoles);
        if (!visibleUsers.Any(u => u.UserId == userId))
            return Forbid();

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

    private async Task<string?> ResolveActorTierAsync()
    {
        var userRoles = await _auth.GetUserRolesAsync(CurrentUserId());
        var names = userRoles.Select(r => r.RoleName).ToHashSet(StringComparer.OrdinalIgnoreCase);
        if (names.Contains("Super Admin")) return "SuperAdmin";
        if (names.Contains("Admin")) return "Admin";
        if (names.Contains("Franchise Owner")) return "FranchiseOwner";
        return null;
    }

    private static IReadOnlyList<RoleResponse> FilterAllowedRoles(string tier, IReadOnlyList<RoleResponse> allRoles) =>
        tier switch
        {
            "SuperAdmin" => allRoles,
            "Admin" => allRoles.Where(r => r.RoleName.Equals("Franchise Owner", StringComparison.OrdinalIgnoreCase)).ToList(),
            "FranchiseOwner" => allRoles.Where(r => !PrivilegedRoles.Contains(r.RoleName)).ToList(),
            _ => Array.Empty<RoleResponse>()
        };

    private static IReadOnlyList<RbacUserResponse> FilterVisibleUsers(
        string tier, long? branchId, IReadOnlyList<RbacUserResponse> allUsers, IReadOnlyList<RoleResponse> allRoles)
    {
        if (tier == "SuperAdmin") return allUsers;

        var roleNameById = allRoles.ToDictionary(r => r.RoleId, r => r.RoleName);
        if (tier == "Admin")
        {
            return allUsers.Where(u =>
                u.RoleIds.Any(id => roleNameById.TryGetValue(id, out var name) &&
                                    name.Equals("Franchise Owner", StringComparison.OrdinalIgnoreCase)))
                .ToList();
        }

        if (tier == "FranchiseOwner")
        {
            return allUsers.Where(u =>
                (!branchId.HasValue || u.BranchId == branchId.Value) &&
                !u.RoleIds.Any(id => roleNameById.TryGetValue(id, out var name) && PrivilegedRoles.Contains(name)))
                .ToList();
        }

        return Array.Empty<RbacUserResponse>();
    }

    private async Task<bool> CanAsync(string permission)
    {
        var userId = CurrentUserId();
        var branchId = CurrentBranchId();
        return await _roles.HasPermissionAsync(userId, branchId, "/users", permission)
            || await _roles.HasPermissionAsync(userId, branchId, "/admin/roles", permission);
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
