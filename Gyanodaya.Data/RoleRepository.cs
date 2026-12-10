using Dapper;
using System.Data;
using System.Text.Json;

namespace Gyanodaya.Data;

public sealed record RoleRow(long RoleId, string RoleName, string? Description,
    bool IsSystemRole, bool IsActive, byte[] RowVersion);

public sealed record RbacPageRow(long PageId, string ModuleName, string PageName, string RoutePath);
public sealed record RbacPermissionRow(long PermissionId, string PermissionName);
public sealed record RbacBranchRow(long BranchId, string BranchName, string BranchCode);
public sealed record RbacCatalogData(
    IReadOnlyList<RbacPageRow> Pages,
    IReadOnlyList<RbacPermissionRow> Permissions,
    IReadOnlyList<RbacBranchRow> Branches);

public sealed record RolePagePermissionRow(
    long PageId, string ModuleName, string PageName, string RoutePath,
    long PermissionId, string PermissionName, bool IsGranted);

public sealed record RolePagePermissionInput(long PageId, long PermissionId, bool IsGranted);

public sealed record RbacUserRow(
    long UserId, string FullName, string UserName, string? Email,
    long? BranchId, string? BranchName, string? BranchCode,
    long? FranchiseId, string? FranchiseDocumentName, bool HasFranchiseDocument,
    bool IsActive, bool IsLocked, string RoleIdsCsv, string RoleNamesCsv);

public sealed record FranchiseCreationRow(long UserId, long BranchId, long FranchiseId);

public sealed record FranchiseDocumentRow(
    long FranchiseId, string FranchiseName, string FranchiseCode, long? OwnerUserId,
    long BranchId, string DocumentFileName, string DocumentContentType, byte[] DocumentData);

public sealed record UserPageAccessRow(
    long PageId, string ModuleName, string PageName, string RoutePath,
    long PermissionId, string PermissionName, bool RoleGranted,
    string AccessMode, bool EffectiveGranted);

public sealed record UserPageOverrideInput(long PageId, long PermissionId, string AccessMode);

public interface IRoleRepository
{
    Task<IReadOnlyList<RoleRow>> GetAllAsync();
    Task<long> CreateAsync(string roleName, string? description, bool isActive, long actorUserId);
    Task<bool> UpdateAsync(long roleId, string roleName, string? description, bool isActive, long actorUserId);
    Task<bool> DeleteAsync(long roleId, long actorUserId);
    Task<bool> HasPermissionAsync(long userId, long? branchId, string routePath, string permissionName);
    Task<bool> IsSuperAdminAsync(long userId);
    Task<RbacCatalogData> GetCatalogAsync();
    Task<IReadOnlyList<RolePagePermissionRow>> GetRolePagePermissionsAsync(long roleId);
    Task<bool> SaveRolePagePermissionsAsync(long roleId, IReadOnlyList<RolePagePermissionInput> items, long actorUserId);
    Task<IReadOnlyList<RbacUserRow>> GetUsersAsync();
    Task<long> CreateUserAsync(string fullName, string userName, string? email, string passwordHash,
        long? branchId, bool isActive, IReadOnlyList<long> roleIds, long actorUserId);
    Task<bool> AssignUserRolesAsync(long userId, IReadOnlyList<long> roleIds, long actorUserId);
    Task<IReadOnlyList<UserPageAccessRow>> GetUserPageAccessAsync(long userId);
    Task<bool> SaveUserPageOverridesAsync(long userId, IReadOnlyList<UserPageOverrideInput> items, long actorUserId);
    Task<bool> UnlockUserAsync(long userId, long actorUserId);
    Task<bool> SetUserActiveAsync(long userId, bool isActive, long actorUserId);
    Task<FranchiseCreationRow> CreateFranchiseUserWithBranchAsync(
        string fullName, string userName, string? email, string passwordHash, bool isActive,
        IReadOnlyList<long> roleIds, string branchName, string branchCode, string? branchAddress,
        string? branchCity, string? branchPhone, string? branchEmail,
        string documentFileName, string documentContentType, byte[] protectedDocumentData, long actorUserId);
    Task<FranchiseDocumentRow?> GetFranchiseDocumentByBranchIdAsync(long branchId);
}

public sealed class RoleRepository : IRoleRepository
{
    private static readonly JsonSerializerOptions WebJson = new(JsonSerializerDefaults.Web);
    private readonly DapperContext _context;

    public RoleRepository(DapperContext context) => _context = context;

    public async Task<IReadOnlyList<RoleRow>> GetAllAsync()
    {
        using var db = _context.CreateConnection();
        var roles = await db.QueryAsync<RoleRow>("dbo.sp_Role_GetAll", commandType: CommandType.StoredProcedure);
        return roles.ToList();
    }

    public async Task<long> CreateAsync(string roleName, string? description, bool isActive, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<long>("dbo.sp_Role_Create",
            new { RoleName = roleName, Description = description, IsActive = isActive, ActorUserId = actorUserId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<bool> UpdateAsync(long roleId, string roleName, string? description, bool isActive, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<bool>("dbo.sp_Role_Update",
            new { RoleId = roleId, RoleName = roleName, Description = description, IsActive = isActive, ActorUserId = actorUserId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<bool> DeleteAsync(long roleId, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<bool>("dbo.sp_Role_Delete",
            new { RoleId = roleId, ActorUserId = actorUserId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<bool> HasPermissionAsync(long userId, long? branchId, string routePath, string permissionName)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<bool>("dbo.sp_Rbac_CheckUserPermission",
            new { UserId = userId, BranchId = branchId, RoutePath = routePath, PermissionName = permissionName },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<bool> IsSuperAdminAsync(long userId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<bool>("dbo.sp_Rbac_IsSuperAdmin",
            new { UserId = userId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<RbacCatalogData> GetCatalogAsync()
    {
        using var db = _context.CreateConnection();
        using var grid = await db.QueryMultipleAsync("dbo.sp_Rbac_GetPagesAndPermissions",
            commandType: CommandType.StoredProcedure);
        var pages = (await grid.ReadAsync<RbacPageRow>()).ToList();
        var permissions = (await grid.ReadAsync<RbacPermissionRow>()).ToList();
        var branches = (await grid.ReadAsync<RbacBranchRow>()).ToList();
        return new RbacCatalogData(pages, permissions, branches);
    }

    public async Task<IReadOnlyList<RolePagePermissionRow>> GetRolePagePermissionsAsync(long roleId)
    {
        using var db = _context.CreateConnection();
        var rows = await db.QueryAsync<RolePagePermissionRow>("dbo.sp_Role_GetPagePermissions",
            new { RoleId = roleId },
            commandType: CommandType.StoredProcedure);
        return rows.ToList();
    }

    public async Task<bool> SaveRolePagePermissionsAsync(long roleId, IReadOnlyList<RolePagePermissionInput> items, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<bool>("dbo.sp_Role_SavePagePermissions",
            new
            {
                RoleId = roleId,
                PermissionsJson = JsonSerializer.Serialize(items, WebJson),
                ActorUserId = actorUserId
            },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<IReadOnlyList<RbacUserRow>> GetUsersAsync()
    {
        using var db = _context.CreateConnection();
        var rows = await db.QueryAsync<RbacUserRow>("dbo.sp_User_GetAllForRbac",
            commandType: CommandType.StoredProcedure);
        return rows.ToList();
    }

    public async Task<long> CreateUserAsync(string fullName, string userName, string? email, string passwordHash,
        long? branchId, bool isActive, IReadOnlyList<long> roleIds, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<long>("dbo.sp_User_CreateForRbac",
            new
            {
                FullName = fullName,
                UserName = userName,
                Email = email,
                PasswordHash = passwordHash,
                BranchId = branchId,
                IsActive = isActive,
                RoleIdsJson = JsonSerializer.Serialize(roleIds, WebJson),
                ActorUserId = actorUserId
            },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<bool> AssignUserRolesAsync(long userId, IReadOnlyList<long> roleIds, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<bool>("dbo.sp_User_AssignRoles",
            new
            {
                UserId = userId,
                RoleIdsJson = JsonSerializer.Serialize(roleIds, WebJson),
                ActorUserId = actorUserId
            },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<IReadOnlyList<UserPageAccessRow>> GetUserPageAccessAsync(long userId)
    {
        using var db = _context.CreateConnection();
        var rows = await db.QueryAsync<UserPageAccessRow>("dbo.sp_User_GetPageAccess",
            new { UserId = userId },
            commandType: CommandType.StoredProcedure);
        return rows.ToList();
    }

    public async Task<bool> SaveUserPageOverridesAsync(long userId, IReadOnlyList<UserPageOverrideInput> items, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<bool>("dbo.sp_User_SavePageOverrides",
            new
            {
                UserId = userId,
                OverridesJson = JsonSerializer.Serialize(items, WebJson),
                ActorUserId = actorUserId
            },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<bool> UnlockUserAsync(long userId, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<bool>("dbo.sp_User_Unlock",
            new { UserId = userId, ActorUserId = actorUserId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<bool> SetUserActiveAsync(long userId, bool isActive, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<bool>("dbo.sp_User_SetActive",
            new { UserId = userId, IsActive = isActive, ActorUserId = actorUserId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<FranchiseCreationRow> CreateFranchiseUserWithBranchAsync(
        string fullName, string userName, string? email, string passwordHash, bool isActive,
        IReadOnlyList<long> roleIds, string branchName, string branchCode, string? branchAddress,
        string? branchCity, string? branchPhone, string? branchEmail,
        string documentFileName, string documentContentType, byte[] protectedDocumentData, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.QuerySingleAsync<FranchiseCreationRow>("dbo.sp_Franchise_CreateWithBranchAndOwner",
            new
            {
                FullName = fullName,
                UserName = userName,
                Email = email,
                PasswordHash = passwordHash,
                IsActive = isActive,
                RoleIdsJson = JsonSerializer.Serialize(roleIds, WebJson),
                BranchName = branchName,
                BranchCode = branchCode,
                BranchAddress = branchAddress,
                BranchCity = branchCity,
                BranchPhone = branchPhone,
                BranchEmail = branchEmail,
                DocumentFileName = documentFileName,
                DocumentContentType = documentContentType,
                DocumentData = protectedDocumentData,
                ActorUserId = actorUserId
            },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<FranchiseDocumentRow?> GetFranchiseDocumentByBranchIdAsync(long branchId)
    {
        using var db = _context.CreateConnection();
        return await db.QuerySingleOrDefaultAsync<FranchiseDocumentRow>("dbo.sp_Franchise_GetDocumentByBranchId",
            new { BranchId = branchId },
            commandType: CommandType.StoredProcedure);
    }
}
