using Gyanodaya.Data;
using Microsoft.AspNetCore.Identity;
using Microsoft.Extensions.Configuration;
using Microsoft.IdentityModel.Tokens;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;

namespace Gyanodaya.Business;

public sealed record CurrentAccessResponse(
    IReadOnlyList<string> Roles,
    IReadOnlyDictionary<string, IReadOnlyList<string>> Permissions);

public sealed record LoginAttemptResult(LoginResponse? Response, string? FailureMessage);

public interface IAuthService
{
    Task<LoginResponse?> LoginAsync(LoginRequest request);
    Task<LoginAttemptResult> LoginWithStatusAsync(LoginRequest request, string? ipAddress = null);
    Task<LoginResponse?> RefreshSessionAsync(string refreshToken, string? ipAddress = null);
    Task RevokeRefreshTokenAsync(string refreshToken, string? ipAddress = null);
    Task<CurrentAccessResponse> GetCurrentAccessAsync(long userId, long? branchId);
}

public sealed class AuthService : IAuthService
{
    private readonly IAuthRepository _repository;
    private readonly IConfiguration _configuration;

    public AuthService(IAuthRepository repository, IConfiguration configuration)
    {
        _repository = repository;
        _configuration = configuration;
    }

    public async Task<LoginResponse?> LoginAsync(LoginRequest request)
    {
        var attempt = await LoginWithStatusAsync(request);
        return attempt.Response;
    }

    public async Task<LoginAttemptResult> LoginWithStatusAsync(LoginRequest request, string? ipAddress = null)
    {
        var user = await _repository.GetByLoginNameAsync(request.UserName.Trim());
        if (user is null || !user.IsActive || user.IsDeleted)
            return new LoginAttemptResult(null, "Invalid username or password.");

        var activelyLocked = user.IsLocked && (!user.LockoutEnd.HasValue || user.LockoutEnd.Value > DateTime.UtcNow);
        if (activelyLocked)
        {
            var waitHint = user.LockoutEnd.HasValue
                ? $" Try again in {Math.Max(1, (int)Math.Ceiling((user.LockoutEnd.Value - DateTime.UtcNow).TotalMinutes))} minute(s) or contact a Super Administrator."
                : " Contact a Super Administrator to unlock your account.";
            return new LoginAttemptResult(null, $"Account is temporarily locked due to failed sign-in attempts.{waitHint}");
        }

        var hasher = new PasswordHasher<LoginUserRow>();
        var verification = hasher.VerifyHashedPassword(user, user.PasswordHash, request.Password);
        if (verification == PasswordVerificationResult.Failed)
        {
            await _repository.UpdateLoginResultAsync(user.UserId, false);
            return new LoginAttemptResult(null, "Invalid username or password.");
        }

        await _repository.UpdateLoginResultAsync(user.UserId, true);
        var refreshToken = GenerateOpaqueToken();
        await _repository.SaveRefreshTokenAsync(user.UserId, HashToken(refreshToken), DateTime.UtcNow.AddDays(7), ipAddress);
        var loginResponse = await BuildLoginResponseAsync(user, refreshToken);
        return new LoginAttemptResult(loginResponse, null);
    }

    public async Task<LoginResponse?> RefreshSessionAsync(string refreshToken, string? ipAddress = null)
    {
        if (string.IsNullOrWhiteSpace(refreshToken)) return null;
        var nextRefresh = GenerateOpaqueToken();
        var user = await _repository.RotateRefreshTokenAsync(
            HashToken(refreshToken),
            HashToken(nextRefresh),
            DateTime.UtcNow.AddDays(7),
            ipAddress);
        if (user is null || !user.IsActive || user.IsDeleted)
            return null;
        return await BuildLoginResponseAsync(user, nextRefresh);
    }

    public Task RevokeRefreshTokenAsync(string refreshToken, string? ipAddress = null) =>
        string.IsNullOrWhiteSpace(refreshToken)
            ? Task.CompletedTask
            : _repository.RevokeRefreshTokenAsync(HashToken(refreshToken), ipAddress);

    private async Task<LoginResponse> BuildLoginResponseAsync(LoginUserRow user, string refreshToken)
    {
        var access = await GetCurrentAccessAsync(user.UserId, user.BranchId);
        var expires = DateTime.UtcNow.AddMinutes(
            int.TryParse(_configuration["Jwt:AccessTokenMinutes"], out var minutes) ? minutes : 480);

        var claims = new List<Claim>
        {
            new(JwtRegisteredClaimNames.Sub, user.UserId.ToString()),
            new(JwtRegisteredClaimNames.UniqueName, user.UserName),
            new("full_name", user.FullName),
            new("branch_id", user.BranchId?.ToString() ?? "")
        };

        var key = new SymmetricSecurityKey(
            Encoding.UTF8.GetBytes(_configuration["Jwt:SigningKey"] ??
                                   throw new InvalidOperationException("JWT signing key is not configured")));
        var credentials = new SigningCredentials(key, SecurityAlgorithms.HmacSha256);
        var token = new JwtSecurityToken(
            issuer: _configuration["Jwt:Issuer"],
            audience: _configuration["Jwt:Audience"],
            claims: claims,
            expires: expires,
            signingCredentials: credentials);
        var accessToken = new JwtSecurityTokenHandler().WriteToken(token);

        return new LoginResponse(accessToken, refreshToken, expires, user.FullName,
            user.UserId, user.BranchId, access.Roles, access.Permissions);
    }

    private static string GenerateOpaqueToken() =>
        Convert.ToHexString(RandomNumberGenerator.GetBytes(64));

    private static string HashToken(string token) =>
        Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(token)));

    public async Task<CurrentAccessResponse> GetCurrentAccessAsync(long userId, long? branchId)
    {
        var permissions = await _repository.GetPermissionsAsync(userId, branchId);
        var permissionMap = permissions
            .GroupBy(x => x.RoutePath)
            .ToDictionary(g => g.Key, g => (IReadOnlyList<string>)g.Select(x => x.PermissionName).Distinct().ToList());
        var roles = (await _repository.GetUserRolesAsync(userId))
            .Select(role => role.RoleName)
            .Distinct()
            .ToList();
        return new CurrentAccessResponse(roles, permissionMap);
    }
}
