using Gyanodaya.Business;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Gyanodaya.API.Controllers;

[ApiController]
[AllowAnonymous]
[Route("api/v1/public")]
public sealed class PublicPortalController : ControllerBase
{
    private readonly IAcademyReadService _academy;

    public PublicPortalController(IAcademyReadService academy) => _academy = academy;

    [HttpGet("home")]
    public async Task<IActionResult> GetHome() => Ok(await _academy.GetPublicHomeAsync());

    [HttpGet("verify-certificate")]
    public async Task<IActionResult> VerifyCertificate([FromQuery] string code = "")
    {
        if (string.IsNullOrWhiteSpace(code) || code.Trim().Length > 60)
            return BadRequest(new { message = "Enter a valid Admission No., Redg No., or Certificate No." });

        var record = await _academy.VerifyCertificateAsync(code);
        if (record is null)
            return NotFound(new { message = "No student or certificate record matched this number." });

        return Ok(record);
    }
}
