using Gyanodaya.Data;

namespace Gyanodaya.Business;

public sealed record SimpleMasterUpsertRequest(string Name, int SortOrder = 0, bool IsActive = true);
public sealed record RegisterUnderUpsertRequest(string DisplayName, string? Designation, long? BranchId, bool IsActive = true);
public sealed record CourseUpsertRequest(long? BranchId, string CourseName, string CourseCode, int? DurationMonths, decimal? DefaultFee, bool IsActive = true);
public sealed record BranchUpsertRequest(string BranchName, string BranchCode, string? Address, string? City, string? Phone, string? Email, bool IsActive = true);
public sealed record CountryUpsertRequest(string CountryName, string? CountryCode, bool IsDefault = false, bool IsActive = true);
public sealed record StateUpsertRequest(long CountryId, string StateName, string? StateCode, bool IsActive = true);
public sealed record DistrictUpsertRequest(long StateId, string DistrictName, bool IsActive = true);
public sealed record SiteAnnouncementUpsertRequest(string OffersText, string NotificationsText, string DefaultMode = "Offers", bool IsEnabled = true);

public interface IMasterDataService
{
    Task<RegistrationOptionsData> GetRegistrationOptionsAsync(long userId, long? branchId);
    Task<AllMastersData> GetAllAsync();
    Task<long> UpsertGenderAsync(long? id, SimpleMasterUpsertRequest request, long actorUserId);
    Task<long> UpsertCategoryAsync(long? id, SimpleMasterUpsertRequest request, long actorUserId);
    Task<long> UpsertLearningModeAsync(long? id, SimpleMasterUpsertRequest request, long actorUserId);
    Task<long> UpsertRegisterUnderAsync(long? id, RegisterUnderUpsertRequest request, long actorUserId);
    Task<long> UpsertCourseAsync(long? id, CourseUpsertRequest request, long actorUserId);
    Task<long> UpsertBranchAsync(long? id, BranchUpsertRequest request, long actorUserId);
    Task<long> UpsertCountryAsync(long? id, CountryUpsertRequest request, long actorUserId);
    Task<long> UpsertStateAsync(long? id, StateUpsertRequest request, long actorUserId);
    Task<long> UpsertDistrictAsync(long? id, DistrictUpsertRequest request, long actorUserId);
    Task<bool> SoftDeleteAsync(string entityType, long id, long actorUserId);
    Task<SiteAnnouncementRow?> GetSiteAnnouncementAsync();
    Task<SiteAnnouncementRow> UpsertSiteAnnouncementAsync(SiteAnnouncementUpsertRequest request, long actorUserId);
}

public sealed class MasterDataService : IMasterDataService
{
    private readonly IMasterDataRepository _repository;

    public MasterDataService(IMasterDataRepository repository) => _repository = repository;

    public Task<RegistrationOptionsData> GetRegistrationOptionsAsync(long userId, long? branchId) =>
        _repository.GetRegistrationOptionsAsync(userId, branchId);

    public Task<AllMastersData> GetAllAsync() =>
        _repository.GetAllAsync();

    public Task<long> UpsertGenderAsync(long? id, SimpleMasterUpsertRequest request, long actorUserId) =>
        _repository.UpsertGenderAsync(id, request.Name.Trim(), request.SortOrder, request.IsActive, actorUserId);

    public Task<long> UpsertCategoryAsync(long? id, SimpleMasterUpsertRequest request, long actorUserId) =>
        _repository.UpsertCategoryAsync(id, request.Name.Trim(), request.SortOrder, request.IsActive, actorUserId);

    public Task<long> UpsertLearningModeAsync(long? id, SimpleMasterUpsertRequest request, long actorUserId) =>
        _repository.UpsertLearningModeAsync(id, request.Name.Trim(), request.SortOrder, request.IsActive, actorUserId);

    public Task<long> UpsertRegisterUnderAsync(long? id, RegisterUnderUpsertRequest request, long actorUserId) =>
        _repository.UpsertRegisterUnderAsync(id, request.DisplayName.Trim(), TrimOrNull(request.Designation), request.BranchId, request.IsActive, actorUserId);

    public Task<long> UpsertCourseAsync(long? id, CourseUpsertRequest request, long actorUserId) =>
        _repository.UpsertCourseAsync(id, request.BranchId, request.CourseName.Trim(), request.CourseCode.Trim().ToUpperInvariant(),
            request.DurationMonths, request.DefaultFee, request.IsActive, actorUserId);

    public Task<long> UpsertBranchAsync(long? id, BranchUpsertRequest request, long actorUserId) =>
        _repository.UpsertBranchAsync(id, request.BranchName.Trim(), request.BranchCode.Trim().ToUpperInvariant(),
            TrimOrNull(request.Address), TrimOrNull(request.City), TrimOrNull(request.Phone), TrimOrNull(request.Email), request.IsActive, actorUserId);

    public Task<long> UpsertCountryAsync(long? id, CountryUpsertRequest request, long actorUserId) =>
        _repository.UpsertCountryAsync(id, request.CountryName.Trim(), TrimOrNull(request.CountryCode)?.ToUpperInvariant(),
            request.IsDefault, request.IsActive, actorUserId);

    public Task<long> UpsertStateAsync(long? id, StateUpsertRequest request, long actorUserId) =>
        _repository.UpsertStateAsync(id, request.CountryId, request.StateName.Trim(), TrimOrNull(request.StateCode)?.ToUpperInvariant(),
            request.IsActive, actorUserId);

    public Task<long> UpsertDistrictAsync(long? id, DistrictUpsertRequest request, long actorUserId) =>
        _repository.UpsertDistrictAsync(id, request.StateId, request.DistrictName.Trim(), request.IsActive, actorUserId);

    public Task<bool> SoftDeleteAsync(string entityType, long id, long actorUserId) =>
        _repository.SoftDeleteAsync(entityType.Trim().ToLowerInvariant(), id, actorUserId);

    public Task<SiteAnnouncementRow?> GetSiteAnnouncementAsync() =>
        _repository.GetSiteAnnouncementAsync();

    public Task<SiteAnnouncementRow> UpsertSiteAnnouncementAsync(SiteAnnouncementUpsertRequest request, long actorUserId) =>
        _repository.UpsertSiteAnnouncementAsync(
            request.OffersText?.Trim() ?? "",
            request.NotificationsText?.Trim() ?? "",
            request.DefaultMode,
            request.IsEnabled,
            actorUserId);

    private static string? TrimOrNull(string? value) =>
        string.IsNullOrWhiteSpace(value) ? null : value.Trim();
}
