using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Gyanodaya.API.Controllers;

[ApiController]
[Route("api/v1")]
public sealed class HealthController : ControllerBase
{
    [AllowAnonymous]
    [HttpGet("health")]
    public IActionResult Get() => Ok(new
    {
        status = "healthy",
        service = "Gyanodaya Academy API",
        timestamp = DateTime.UtcNow
    });
}
