namespace Gyanodaya.Business;

public sealed record LoginRequest(string UserName, string Password);
public sealed record LoginResponse(string AccessToken, string RefreshToken, DateTime ExpiresAt,
    string FullName, long UserId, long? BranchId, IReadOnlyList<string> Roles,
    IReadOnlyDictionary<string, IReadOnlyList<string>> Permissions);
