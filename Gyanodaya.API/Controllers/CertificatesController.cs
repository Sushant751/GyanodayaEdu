using Gyanodaya.Business;
using Gyanodaya.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Data.SqlClient;
using System.Security.Claims;

namespace Gyanodaya.API.Controllers;

public sealed record CertificateRequestCreateBody(long StudentId, string? Remarks);
public sealed record CertificateReviewBody(string? Remarks);
public sealed record CertificateGenerateBody(string? PerformanceNote);

[ApiController]
[Authorize]
[Route("api/v1/certificates")]
public sealed class CertificatesController : ControllerBase
{
    private readonly ICertificateService _certificates;
    private readonly IRoleManagementService _authorization;
    private readonly IAuthRepository _auth;

    public CertificatesController(
        ICertificateService certificates,
        IRoleManagementService authorization,
        IAuthRepository auth)
    {
        _certificates = certificates;
        _authorization = authorization;
        _auth = auth;
    }

    [HttpGet("requests")]
    public async Task<IActionResult> GetRequests([FromQuery] string? status = null, [FromQuery] string? search = null)
    {
        if (!await CanViewStudentsAsync()) return Forbid();
        var tier = await ResolveActorTierAsync();
        if (tier is not ("SuperAdmin" or "Admin" or "FranchiseOwner")) return Forbid();

        var isGlobal = tier is "SuperAdmin" or "Admin";
        return Ok(await _certificates.GetRequestsAsync(CurrentUserId(), CurrentBranchId(), isGlobal, status, search));
    }

    [HttpPost("request")]
    public async Task<IActionResult> RequestCertificate([FromBody] CertificateRequestCreateBody body)
    {
        if (!await CanViewStudentsAsync()) return Forbid();
        var tier = await ResolveActorTierAsync();
        if (tier is not ("SuperAdmin" or "Admin" or "FranchiseOwner")) return Forbid();
        if (body.StudentId <= 0)
            return BadRequest(new { message = "Valid student is required." });

        var isGlobal = tier is "SuperAdmin" or "Admin";
        try
        {
            var id = await _certificates.RequestAsync(body.StudentId, CurrentUserId(), CurrentBranchId(), isGlobal, body.Remarks);
            return StatusCode(StatusCodes.Status201Created, new { certificateRequestId = id });
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return Conflict(new { message = ex.Message });
        }
    }

    [HttpPost("{requestId:long}/approve")]
    public async Task<IActionResult> Approve(long requestId, [FromBody] CertificateReviewBody? body = null)
    {
        if (!await CanViewStudentsAsync()) return Forbid();
        var tier = await ResolveActorTierAsync();
        if (tier is not ("SuperAdmin" or "Admin"))
            return StatusCode(StatusCodes.Status403Forbidden, new { message = "Only Admin or Super Admin can approve certificate requests." });

        try
        {
            var status = await _certificates.ReviewAsync(requestId, true, body?.Remarks, CurrentUserId());
            return Ok(new { status });
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return BadRequest(new { message = ex.Message });
        }
    }

    [HttpPost("{requestId:long}/reject")]
    public async Task<IActionResult> Reject(long requestId, [FromBody] CertificateReviewBody? body = null)
    {
        if (!await CanViewStudentsAsync()) return Forbid();
        var tier = await ResolveActorTierAsync();
        if (tier is not ("SuperAdmin" or "Admin"))
            return StatusCode(StatusCodes.Status403Forbidden, new { message = "Only Admin or Super Admin can reject certificate requests." });

        try
        {
            var status = await _certificates.ReviewAsync(requestId, false, body?.Remarks, CurrentUserId());
            return Ok(new { status });
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return BadRequest(new { message = ex.Message });
        }
    }

    [HttpPost("{requestId:long}/upload")]
    [RequestSizeLimit(12_000_000)]
    public async Task<IActionResult> UploadCertificate(long requestId, IFormFile? certificateFile)
    {
        if (!await CanViewStudentsAsync()) return Forbid();
        var tier = await ResolveActorTierAsync();
        if (tier is not ("SuperAdmin" or "Admin"))
            return StatusCode(StatusCodes.Status403Forbidden, new { message = "Only Admin or Super Admin can upload certificates." });

        if (certificateFile is null || certificateFile.Length == 0)
            return BadRequest(new { message = "Select a certificate file (PDF, PNG, or JPEG)." });
        if (certificateFile.Length > 10_000_000)
            return BadRequest(new { message = "Certificate file must be 10 MB or smaller." });

        var ext = Path.GetExtension(certificateFile.FileName).ToLowerInvariant();
        if (ext is not (".pdf" or ".png" or ".jpg" or ".jpeg"))
            return BadRequest(new { message = "Only PDF, PNG, or JPEG certificate files are allowed." });

        byte[] bytes;
        await using (var stream = certificateFile.OpenReadStream())
        {
            using var buffer = new MemoryStream();
            await stream.CopyToAsync(buffer);
            bytes = buffer.ToArray();
        }

        if (!HasAllowedSignature(bytes, ext))
            return BadRequest(new { message = "Certificate file content does not match PDF/PNG/JPEG format." });

        var contentType = ext switch
        {
            ".pdf" => "application/pdf",
            ".png" => "image/png",
            _ => "image/jpeg"
        };

        try
        {
            var issued = await _certificates.UploadAsync(requestId, certificateFile.FileName, contentType, bytes, CurrentUserId());
            return Ok(issued);
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return BadRequest(new { message = ex.Message });
        }
    }

    [HttpPost("{requestId:long}/generate")]
    public async Task<IActionResult> GenerateCertificate(long requestId, [FromBody] CertificateGenerateBody? body = null)
    {
        if (!await CanViewStudentsAsync()) return Forbid();
        var tier = await ResolveActorTierAsync();
        if (tier is not ("SuperAdmin" or "Admin"))
            return StatusCode(StatusCodes.Status403Forbidden, new { message = "Only Admin or Super Admin can generate certificates." });

        try
        {
            var issued = await _certificates.GenerateAsync(requestId, body?.PerformanceNote, CurrentUserId());
            return Ok(issued);
        }
        catch (InvalidOperationException ex)
        {
            return BadRequest(new { message = ex.Message });
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return BadRequest(new { message = ex.Message });
        }
    }

    [HttpGet("{requestId:long}/download")]
    public async Task<IActionResult> Download(long requestId)
    {
        if (!await CanViewStudentsAsync()) return Forbid();
        var tier = await ResolveActorTierAsync();
        if (tier is not ("SuperAdmin" or "Admin" or "FranchiseOwner")) return Forbid();

        var doc = await _certificates.GetDownloadAsync(requestId);
        if (doc is null)
            return NotFound(new { message = "Issued certificate not found." });

        if (tier == "FranchiseOwner" && CurrentBranchId() != doc.BranchId)
            return Forbid();

        Response.Headers.ContentDisposition = $"inline; filename=\"{doc.FileName.Replace("\"", "")}\"";
        return File(doc.Data, doc.ContentType);
    }

    private static bool HasAllowedSignature(byte[] bytes, string ext) =>
        ext switch
        {
            ".pdf" => bytes.Length >= 5 && bytes[0] == 0x25 && bytes[1] == 0x50 && bytes[2] == 0x44 && bytes[3] == 0x46 && bytes[4] == 0x2D,
            ".png" => bytes.Length >= 4 && bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47,
            ".jpg" or ".jpeg" => bytes.Length >= 3 && bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF,
            _ => false
        };

    private async Task<bool> CanViewStudentsAsync() =>
        await _authorization.HasPermissionAsync(CurrentUserId(), CurrentBranchId(), "/students", "View");

    private async Task<string?> ResolveActorTierAsync()
    {
        var userRoles = await _auth.GetUserRolesAsync(CurrentUserId());
        var names = userRoles.Select(r => r.RoleName).ToHashSet(StringComparer.OrdinalIgnoreCase);
        if (names.Contains("Super Admin")) return "SuperAdmin";
        if (names.Contains("Admin")) return "Admin";
        if (names.Contains("Franchise Owner")) return "FranchiseOwner";
        return null;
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
