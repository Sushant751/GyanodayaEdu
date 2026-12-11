using Gyanodaya.Business;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Security.Claims;

namespace Gyanodaya.API.Controllers;

[ApiController]
[Route("api/v1/auth")]
public sealed class AuthController : ControllerBase
{
    private readonly IAuthService _authService;
    private readonly IExamService _examService;
    private readonly IHostEnvironment _environment;

    public AuthController(IAuthService authService, IExamService examService, IHostEnvironment environment)
    {
        _authService = authService;
        _examService = examService;
        _environment = environment;
    }

    [AllowAnonymous]
    [HttpPost("login")]
    [ProducesResponseType(typeof(LoginResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> Login([FromBody] LoginRequest request)
    {
        var ip = HttpContext.Connection.RemoteIpAddress?.ToString();
        var attempt = await _authService.LoginWithStatusAsync(request, ip);
        if (attempt.Response is null)
            return Unauthorized(new { message = attempt.FailureMessage ?? "Invalid username or password." });
        var result = attempt.Response;

        AppendRefreshCookie(result.RefreshToken);
        return Ok(new
        {
            result.AccessToken,
            result.ExpiresAt,
            result.FullName,
            result.UserId,
            result.BranchId,
            result.Roles,
            result.Permissions
        });
    }

    [AllowAnonymous]
    [HttpPost("refresh")]
    public async Task<IActionResult> Refresh()
    {
        var cookieToken = Request.Cookies["refreshToken"];
        if (string.IsNullOrWhiteSpace(cookieToken))
            return Unauthorized(new { message = "Session has expired. Please sign in again." });

        var ip = HttpContext.Connection.RemoteIpAddress?.ToString();
        var result = await _authService.RefreshSessionAsync(cookieToken, ip);
        if (result is null)
        {
            Response.Cookies.Delete("refreshToken", BuildRefreshCookieOptions());
            return Unauthorized(new { message = "Session has expired. Please sign in again." });
        }

        AppendRefreshCookie(result.RefreshToken);
        return Ok(new
        {
            result.AccessToken,
            result.ExpiresAt,
            result.FullName,
            result.UserId,
            result.BranchId,
            result.Roles,
            result.Permissions
        });
    }

    [AllowAnonymous]
    [HttpPost("student-login")]
    public async Task<IActionResult> StudentLogin([FromBody] StudentLoginRequest request)
    {
        var (response, error) = await _examService.StudentLoginAsync(request);
        if (response is null)
            return Unauthorized(new { message = error ?? "Invalid student credentials." });
        return Ok(response);
    }

    [Authorize]
    [HttpGet("access")]
    public async Task<IActionResult> GetAccess()
    {
        if (string.Equals(User.FindFirstValue("account_type"), "student", StringComparison.OrdinalIgnoreCase))
        {
            return Ok(new CurrentAccessResponse(
                ["Student"],
                new Dictionary<string, IReadOnlyList<string>>
                {
                    ["/student-exams"] = ["View", "Add"]
                }));
        }
        var userIdValue = User.FindFirstValue("sub") ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (!long.TryParse(userIdValue, out var userId))
            return Unauthorized();
        var branchClaim = User.FindFirstValue("branch_id");
        long? branchId = long.TryParse(branchClaim, out var parsedBranch) ? parsedBranch : null;
        return Ok(await _authService.GetCurrentAccessAsync(userId, branchId));
    }

    [AllowAnonymous]
    [HttpPost("logout")]
    public async Task<IActionResult> Logout()
    {
        var cookieToken = Request.Cookies["refreshToken"];
        if (!string.IsNullOrWhiteSpace(cookieToken))
        {
            var ip = HttpContext.Connection.RemoteIpAddress?.ToString();
            await _authService.RevokeRefreshTokenAsync(cookieToken, ip);
        }
        Response.Cookies.Delete("refreshToken", BuildRefreshCookieOptions());
        return Ok(new { message = "Logged out." });
    }

    private void AppendRefreshCookie(string refreshToken) =>
        Response.Cookies.Append("refreshToken", refreshToken, BuildRefreshCookieOptions(DateTimeOffset.UtcNow.AddDays(7)));

    private CookieOptions BuildRefreshCookieOptions(DateTimeOffset? expires = null)
    {
        var crossSiteHttps = Request.IsHttps || !_environment.IsDevelopment();
        return new CookieOptions
        {
            HttpOnly = true,
            Secure = crossSiteHttps,
            SameSite = crossSiteHttps ? SameSiteMode.None : SameSiteMode.Lax,
            Expires = expires
        };
    }
}
