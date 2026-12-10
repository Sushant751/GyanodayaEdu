using Gyanodaya.Data;
using Microsoft.AspNetCore.DataProtection;
using Microsoft.AspNetCore.Identity;

namespace Gyanodaya.Business;

public sealed record RoleResponse(long RoleId, string RoleName, string? Description, bool IsSystemRole, bool IsActive);
public sealed record RoleUpsertRequest(
    string RoleName,
    string? Description,
    bool IsActive = true,
    IReadOnlyList<RolePagePermissionInput>? Permissions = null);

public sealed record RbacUserResponse(
    long UserId,
    string FullName,
    string UserName,
    string? Email,
    long? BranchId,
    string? BranchName,
    string? BranchCode,
    long? FranchiseId,
    string? FranchiseDocumentName,
    bool HasFranchiseDocument,
    bool IsActive,
    bool IsLocked,
    IReadOnlyList<long> RoleIds,
    string RoleNames);

public sealed record CreateRbacUserRequest(
    string FullName,
    string UserName,
    string? Email,
    string Password,
    long? BranchId,
    bool IsActive = true,
    IReadOnlyList<long>? RoleIds = null);

public sealed record AssignUserRolesRequest(IReadOnlyList<long> RoleIds);

public sealed record CreateFranchiseWithBranchRequest(
    string FullName,
    string UserName,
    string? Email,
    string Password,
    bool IsActive,
    IReadOnlyList<long> RoleIds,
    string BranchName,
    string BranchCode,
    string? BranchAddress,
    string? BranchCity,
    string? BranchPhone,
    string? BranchEmail,
    string DocumentFileName,
    string DocumentContentType,
    byte[] DocumentData);

public sealed record FranchiseDocumentResult(
    long FranchiseId,
    string FranchiseName,
    string FranchiseCode,
    long? OwnerUserId,
    long BranchId,
    string DocumentFileName,
    string DocumentContentType,
    byte[] DocumentData);

public interface IRoleManagementService
{
    Task<IReadOnlyList<RoleResponse>> GetAllAsync();
    Task<long> CreateAsync(RoleUpsertRequest request, long actorUserId);
    Task<bool> UpdateAsync(long roleId, RoleUpsertRequest request, long actorUserId);
    Task<bool> DeleteAsync(long roleId, long actorUserId);
    Task<bool> HasPermissionAsync(long userId, long? branchId, string routePath, string permissionName);
    Task<bool> IsSuperAdminAsync(long userId);
    Task<RbacCatalogData> GetCatalogAsync();
    Task<IReadOnlyList<RolePagePermissionRow>> GetRolePagePermissionsAsync(long roleId);
    Task<bool> SaveRolePagePermissionsAsync(long roleId, IReadOnlyList<RolePagePermissionInput> items, long actorUserId);
    Task<IReadOnlyList<RbacUserResponse>> GetUsersAsync();
    Task<long> CreateUserAsync(CreateRbacUserRequest request, long actorUserId);
    Task<bool> AssignUserRolesAsync(long userId, IReadOnlyList<long> roleIds, long actorUserId);
    Task<IReadOnlyList<UserPageAccessRow>> GetUserPageAccessAsync(long userId);
    Task<bool> SaveUserPageOverridesAsync(long userId, IReadOnlyList<UserPageOverrideInput> items, long actorUserId);
    Task<bool> UnlockUserAsync(long userId, long actorUserId);
    Task<bool> SetUserActiveAsync(long userId, bool isActive, long actorUserId);
    Task<FranchiseCreationRow> CreateFranchiseUserWithBranchAsync(CreateFranchiseWithBranchRequest request, long actorUserId);
    Task<FranchiseDocumentResult?> GetFranchiseDocumentByBranchIdAsync(long branchId);
}

public sealed class RoleManagementService : IRoleManagementService
{
    private readonly IRoleRepository _repository;
    private readonly IDataProtector _docProtector;

    public RoleManagementService(IRoleRepository repository, IDataProtectionProvider protectionProvider)
    {
        _repository = repository;
        _docProtector = protectionProvider.CreateProtector("Gyanodaya.Franchise.Document.v1");
    }

    public async Task<IReadOnlyList<RoleResponse>> GetAllAsync()
    {
        var roles = await _repository.GetAllAsync();
        return roles.Select(role => new RoleResponse(
            role.RoleId, role.RoleName, role.Description, role.IsSystemRole, role.IsActive)).ToList();
    }

    public async Task<long> CreateAsync(RoleUpsertRequest request, long actorUserId)
    {
        var roleId = await _repository.CreateAsync(
            request.RoleName.Trim(), request.Description?.Trim(), request.IsActive, actorUserId);
        if (request.Permissions is { Count: > 0 })
            await _repository.SaveRolePagePermissionsAsync(roleId, request.Permissions, actorUserId);
        return roleId;
    }

    public async Task<bool> UpdateAsync(long roleId, RoleUpsertRequest request, long actorUserId)
    {
        var updated = await _repository.UpdateAsync(
            roleId, request.RoleName.Trim(), request.Description?.Trim(), request.IsActive, actorUserId);
        if (updated && request.Permissions is { Count: > 0 })
            await _repository.SaveRolePagePermissionsAsync(roleId, request.Permissions, actorUserId);
        return updated;
    }

    public Task<bool> DeleteAsync(long roleId, long actorUserId) =>
        _repository.DeleteAsync(roleId, actorUserId);

    public Task<bool> HasPermissionAsync(long userId, long? branchId, string routePath, string permissionName) =>
        _repository.HasPermissionAsync(userId, branchId, routePath, permissionName);

    public Task<bool> IsSuperAdminAsync(long userId) =>
        _repository.IsSuperAdminAsync(userId);

    public Task<RbacCatalogData> GetCatalogAsync() =>
        _repository.GetCatalogAsync();

    public Task<IReadOnlyList<RolePagePermissionRow>> GetRolePagePermissionsAsync(long roleId) =>
        _repository.GetRolePagePermissionsAsync(roleId);

    public Task<bool> SaveRolePagePermissionsAsync(long roleId, IReadOnlyList<RolePagePermissionInput> items, long actorUserId) =>
        _repository.SaveRolePagePermissionsAsync(roleId, items, actorUserId);

    public async Task<IReadOnlyList<RbacUserResponse>> GetUsersAsync()
    {
        var users = await _repository.GetUsersAsync();
        return users.Select(u => new RbacUserResponse(
            u.UserId,
            u.FullName,
            u.UserName,
            u.Email,
            u.BranchId,
            u.BranchName,
            u.BranchCode,
            u.FranchiseId,
            u.FranchiseDocumentName,
            u.HasFranchiseDocument,
            u.IsActive,
            u.IsLocked,
            string.IsNullOrWhiteSpace(u.RoleIdsCsv)
                ? Array.Empty<long>()
                : u.RoleIdsCsv.Split(',', StringSplitOptions.RemoveEmptyEntries)
                    .Select(id => long.TryParse(id, out var parsed) ? parsed : 0)
                    .Where(id => id > 0)
                    .ToList(),
            u.RoleNamesCsv)).ToList();
    }

    public Task<long> CreateUserAsync(CreateRbacUserRequest request, long actorUserId)
    {
        var hasher = new PasswordHasher<object>();
        var passwordHash = hasher.HashPassword(new object(), request.Password);
        return _repository.CreateUserAsync(
            request.FullName.Trim(),
            request.UserName.Trim(),
            string.IsNullOrWhiteSpace(request.Email) ? null : request.Email.Trim(),
            passwordHash,
            request.BranchId,
            request.IsActive,
            request.RoleIds ?? Array.Empty<long>(),
            actorUserId);
    }

    public Task<bool> AssignUserRolesAsync(long userId, IReadOnlyList<long> roleIds, long actorUserId) =>
        _repository.AssignUserRolesAsync(userId, roleIds, actorUserId);

    public Task<IReadOnlyList<UserPageAccessRow>> GetUserPageAccessAsync(long userId) =>
        _repository.GetUserPageAccessAsync(userId);

    public Task<bool> SaveUserPageOverridesAsync(long userId, IReadOnlyList<UserPageOverrideInput> items, long actorUserId) =>
        _repository.SaveUserPageOverridesAsync(userId, items, actorUserId);

    public Task<bool> UnlockUserAsync(long userId, long actorUserId) =>
        _repository.UnlockUserAsync(userId, actorUserId);

    public Task<bool> SetUserActiveAsync(long userId, bool isActive, long actorUserId) =>
        _repository.SetUserActiveAsync(userId, isActive, actorUserId);

    public Task<FranchiseCreationRow> CreateFranchiseUserWithBranchAsync(CreateFranchiseWithBranchRequest request, long actorUserId)
    {
        var hasher = new PasswordHasher<object>();
        var passwordHash = hasher.HashPassword(new object(), request.Password);
        var protectedBytes = _docProtector.Protect(request.DocumentData);
        return _repository.CreateFranchiseUserWithBranchAsync(
            request.FullName.Trim(),
            request.UserName.Trim(),
            string.IsNullOrWhiteSpace(request.Email) ? null : request.Email.Trim(),
            passwordHash,
            request.IsActive,
            request.RoleIds,
            request.BranchName.Trim(),
            request.BranchCode.Trim().ToUpperInvariant(),
            string.IsNullOrWhiteSpace(request.BranchAddress) ? null : request.BranchAddress.Trim(),
            string.IsNullOrWhiteSpace(request.BranchCity) ? null : request.BranchCity.Trim(),
            string.IsNullOrWhiteSpace(request.BranchPhone) ? null : request.BranchPhone.Trim(),
            string.IsNullOrWhiteSpace(request.BranchEmail) ? null : request.BranchEmail.Trim(),
            Path.GetFileName(request.DocumentFileName),
            request.DocumentContentType,
            protectedBytes,
            actorUserId);
    }

    public async Task<FranchiseDocumentResult?> GetFranchiseDocumentByBranchIdAsync(long branchId)
    {
        var row = await _repository.GetFranchiseDocumentByBranchIdAsync(branchId);
        if (row is null) return null;
        var data = _docProtector.Unprotect(row.DocumentData);
        return new FranchiseDocumentResult(
            row.FranchiseId,
            row.FranchiseName,
            row.FranchiseCode,
            row.OwnerUserId,
            row.BranchId,
            row.DocumentFileName,
            row.DocumentContentType,
            data);
    }
}
