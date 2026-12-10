using Dapper;
using System.Data;

namespace Gyanodaya.Data;

public sealed record LoginUserRow(
    long UserId, long? BranchId, string FullName, string? Email, string? Phone,
    string UserName, string PasswordHash, bool IsActive, bool IsLocked,
    DateTime? LockoutEnd, int FailedLoginCount, DateTime? LastLoginAt, bool IsDeleted);

public sealed record PermissionRow(
    long PageId, string ModuleName, string PageName, string RoutePath, string PermissionName);

public sealed record UserRoleRow(long RoleId, string RoleName, bool IsSystemRole);

public interface IAuthRepository
{
    Task<LoginUserRow?> GetByLoginNameAsync(string loginName);
    Task UpdateLoginResultAsync(long userId, bool succeeded);
    Task<IReadOnlyList<PermissionRow>> GetPermissionsAsync(long userId, long? branchId);
    Task<IReadOnlyList<UserRoleRow>> GetUserRolesAsync(long userId);
    Task SaveRefreshTokenAsync(long userId, string tokenHash, DateTime expiresAt, string? ipAddress);
    Task<LoginUserRow?> RotateRefreshTokenAsync(string tokenHash, string newTokenHash, DateTime newExpiresAt, string? ipAddress);
    Task RevokeRefreshTokenAsync(string tokenHash, string? ipAddress);
}

public sealed class AuthRepository : IAuthRepository
{
    private readonly DapperContext _context;

    public AuthRepository(DapperContext context) => _context = context;

    public async Task<LoginUserRow?> GetByLoginNameAsync(string loginName)
    {
        using var db = _context.CreateConnection();
        return await db.QueryFirstOrDefaultAsync<LoginUserRow>(
            "dbo.sp_User_GetByLoginName",
            new { LoginName = loginName },
            commandType: CommandType.StoredProcedure);
    }

    public async Task UpdateLoginResultAsync(long userId, bool succeeded)
    {
        using var db = _context.CreateConnection();
        await db.ExecuteAsync(
            "dbo.sp_User_UpdateLoginResult",
            new { UserId = userId, Succeeded = succeeded },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<IReadOnlyList<PermissionRow>> GetPermissionsAsync(long userId, long? branchId)
    {
        using var db = _context.CreateConnection();
        var rows = await db.QueryAsync<PermissionRow>(
            "dbo.sp_Rbac_GetUserPermissions",
            new { UserId = userId, BranchId = branchId },
            commandType: CommandType.StoredProcedure);
        return rows.ToList();
    }

    public async Task<IReadOnlyList<UserRoleRow>> GetUserRolesAsync(long userId)
    {
        using var db = _context.CreateConnection();
        var rows = await db.QueryAsync<UserRoleRow>(
            "dbo.sp_Auth_GetUserRoles",
            new { UserId = userId },
            commandType: CommandType.StoredProcedure);
        return rows.ToList();
    }

    public async Task SaveRefreshTokenAsync(long userId, string tokenHash, DateTime expiresAt, string? ipAddress)
    {
        using var db = _context.CreateConnection();
        await db.ExecuteAsync(
            "dbo.sp_Auth_SaveRefreshToken",
            new { UserId = userId, TokenHash = tokenHash, ExpiresAt = expiresAt, IpAddress = ipAddress },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<LoginUserRow?> RotateRefreshTokenAsync(string tokenHash, string newTokenHash, DateTime newExpiresAt, string? ipAddress)
    {
        using var db = _context.CreateConnection();
        return await db.QueryFirstOrDefaultAsync<LoginUserRow>(
            "dbo.sp_Auth_RotateRefreshToken",
            new { TokenHash = tokenHash, NewTokenHash = newTokenHash, NewExpiresAt = newExpiresAt, IpAddress = ipAddress },
            commandType: CommandType.StoredProcedure);
    }

    public async Task RevokeRefreshTokenAsync(string tokenHash, string? ipAddress)
    {
        using var db = _context.CreateConnection();
        await db.ExecuteAsync(
            "dbo.sp_Auth_RevokeRefreshToken",
            new { TokenHash = tokenHash, IpAddress = ipAddress },
            commandType: CommandType.StoredProcedure);
    }
}
