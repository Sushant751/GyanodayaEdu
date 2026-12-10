using Dapper;
using System.Data;

namespace Gyanodaya.Data;

public sealed record GenderMasterRow(long GenderId, string GenderName, int SortOrder, bool IsActive);
public sealed record CourseMasterRow(long CourseId, long? BranchId, string? BranchName, string CourseName, string CourseCode, int? DurationMonths, decimal? DefaultFee, bool IsActive);
public sealed record RegisterUnderMasterRow(long RegisterUnderId, string DisplayName, string? Designation, long? BranchId, string? BranchName, bool IsActive);
public sealed record BranchMasterRow(long BranchId, string BranchName, string BranchCode, string? Address, string? City, string? Phone, string? Email, bool IsActive);
public sealed record CategoryMasterRow(long CategoryId, string CategoryName, int SortOrder, bool IsActive);
public sealed record LearningModeMasterRow(long LearningModeId, string ModeName, int SortOrder, bool IsActive);
public sealed record CountryMasterRow(long CountryId, string CountryName, string? CountryCode, bool IsDefault, bool IsActive);
public sealed record StateMasterRow(long StateId, long CountryId, string CountryName, string StateName, string? StateCode, bool IsActive);
public sealed record DistrictMasterRow(long DistrictId, long StateId, string StateName, string DistrictName, bool IsActive);
public sealed record SiteAnnouncementRow(long AnnouncementId, string OffersText, string NotificationsText, string DefaultMode, bool IsEnabled, DateTime UpdatedAt);

public sealed record RegistrationGenderOption(long GenderId, string GenderName);
public sealed record RegistrationCourseOption(long CourseId, string CourseName, string CourseCode, int? DurationMonths, decimal? DefaultFee, long? BranchId);
public sealed record RegistrationRegisterUnderOption(long RegisterUnderId, string DisplayName, string? Designation, long? BranchId);
public sealed record RegistrationBranchOption(long BranchId, string BranchName, string BranchCode);
public sealed record RegistrationCategoryOption(long CategoryId, string CategoryName);
public sealed record RegistrationLearningModeOption(long LearningModeId, string ModeName);
public sealed record RegistrationCountryOption(long CountryId, string CountryName, string? CountryCode, bool IsDefault);
public sealed record RegistrationStateOption(long StateId, long CountryId, string StateName, string? StateCode);
public sealed record RegistrationDistrictOption(long DistrictId, long StateId, string DistrictName);

public sealed record RegistrationOptionsData(
    IReadOnlyList<RegistrationGenderOption> Genders,
    IReadOnlyList<RegistrationCourseOption> Courses,
    IReadOnlyList<RegistrationRegisterUnderOption> RegisterUnders,
    IReadOnlyList<RegistrationBranchOption> Branches,
    IReadOnlyList<RegistrationCategoryOption> Categories,
    IReadOnlyList<RegistrationLearningModeOption> LearningModes,
    IReadOnlyList<RegistrationCountryOption> Countries,
    IReadOnlyList<RegistrationStateOption> States,
    IReadOnlyList<RegistrationDistrictOption> Districts);

public sealed record AllMastersData(
    IReadOnlyList<GenderMasterRow> Genders,
    IReadOnlyList<CourseMasterRow> Courses,
    IReadOnlyList<RegisterUnderMasterRow> RegisterUnders,
    IReadOnlyList<BranchMasterRow> Branches,
    IReadOnlyList<CategoryMasterRow> Categories,
    IReadOnlyList<LearningModeMasterRow> LearningModes,
    IReadOnlyList<CountryMasterRow> Countries,
    IReadOnlyList<StateMasterRow> States,
    IReadOnlyList<DistrictMasterRow> Districts);

public interface IMasterDataRepository
{
    Task<RegistrationOptionsData> GetRegistrationOptionsAsync(long userId, long? branchId);
    Task<AllMastersData> GetAllAsync();
    Task<long> UpsertGenderAsync(long? id, string name, int sortOrder, bool isActive, long actorUserId);
    Task<long> UpsertCategoryAsync(long? id, string name, int sortOrder, bool isActive, long actorUserId);
    Task<long> UpsertLearningModeAsync(long? id, string name, int sortOrder, bool isActive, long actorUserId);
    Task<long> UpsertRegisterUnderAsync(long? id, string displayName, string? designation, long? branchId, bool isActive, long actorUserId);
    Task<long> UpsertCourseAsync(long? id, long? branchId, string courseName, string courseCode, int? durationMonths, decimal? defaultFee, bool isActive, long actorUserId);
    Task<long> UpsertBranchAsync(long? id, string branchName, string branchCode, string? address, string? city, string? phone, string? email, bool isActive, long actorUserId);
    Task<long> UpsertCountryAsync(long? id, string countryName, string? countryCode, bool isDefault, bool isActive, long actorUserId);
    Task<long> UpsertStateAsync(long? id, long countryId, string stateName, string? stateCode, bool isActive, long actorUserId);
    Task<long> UpsertDistrictAsync(long? id, long stateId, string districtName, bool isActive, long actorUserId);
    Task<bool> SoftDeleteAsync(string entityType, long id, long actorUserId);
    Task<SiteAnnouncementRow?> GetSiteAnnouncementAsync();
    Task<SiteAnnouncementRow> UpsertSiteAnnouncementAsync(string offersText, string notificationsText, string defaultMode, bool isEnabled, long actorUserId);
}

public sealed class MasterDataRepository : IMasterDataRepository
{
    private readonly DapperContext _context;

    public MasterDataRepository(DapperContext context) => _context = context;

    public async Task<RegistrationOptionsData> GetRegistrationOptionsAsync(long userId, long? branchId)
    {
        using var db = _context.CreateConnection();
        using var grid = await db.QueryMultipleAsync("dbo.sp_Master_GetRegistrationOptions",
            new { UserId = userId, BranchId = branchId },
            commandType: CommandType.StoredProcedure);
        return new RegistrationOptionsData(
            (await grid.ReadAsync<RegistrationGenderOption>()).ToList(),
            (await grid.ReadAsync<RegistrationCourseOption>()).ToList(),
            (await grid.ReadAsync<RegistrationRegisterUnderOption>()).ToList(),
            (await grid.ReadAsync<RegistrationBranchOption>()).ToList(),
            (await grid.ReadAsync<RegistrationCategoryOption>()).ToList(),
            (await grid.ReadAsync<RegistrationLearningModeOption>()).ToList(),
            (await grid.ReadAsync<RegistrationCountryOption>()).ToList(),
            (await grid.ReadAsync<RegistrationStateOption>()).ToList(),
            (await grid.ReadAsync<RegistrationDistrictOption>()).ToList());
    }

    public async Task<AllMastersData> GetAllAsync()
    {
        using var db = _context.CreateConnection();
        using var grid = await db.QueryMultipleAsync("dbo.sp_Master_GetAll",
            commandType: CommandType.StoredProcedure);
        return new AllMastersData(
            (await grid.ReadAsync<GenderMasterRow>()).ToList(),
            (await grid.ReadAsync<CourseMasterRow>()).ToList(),
            (await grid.ReadAsync<RegisterUnderMasterRow>()).ToList(),
            (await grid.ReadAsync<BranchMasterRow>()).ToList(),
            (await grid.ReadAsync<CategoryMasterRow>()).ToList(),
            (await grid.ReadAsync<LearningModeMasterRow>()).ToList(),
            (await grid.ReadAsync<CountryMasterRow>()).ToList(),
            (await grid.ReadAsync<StateMasterRow>()).ToList(),
            (await grid.ReadAsync<DistrictMasterRow>()).ToList());
    }

    public async Task<long> UpsertGenderAsync(long? id, string name, int sortOrder, bool isActive, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<long>("dbo.sp_Master_Gender_Upsert",
            new { Id = id, Name = name, SortOrder = sortOrder, IsActive = isActive, ActorUserId = actorUserId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<long> UpsertCategoryAsync(long? id, string name, int sortOrder, bool isActive, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<long>("dbo.sp_Master_Category_Upsert",
            new { Id = id, Name = name, SortOrder = sortOrder, IsActive = isActive, ActorUserId = actorUserId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<long> UpsertLearningModeAsync(long? id, string name, int sortOrder, bool isActive, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<long>("dbo.sp_Master_LearningMode_Upsert",
            new { Id = id, Name = name, SortOrder = sortOrder, IsActive = isActive, ActorUserId = actorUserId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<long> UpsertRegisterUnderAsync(long? id, string displayName, string? designation, long? branchId, bool isActive, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<long>("dbo.sp_Master_RegisterUnder_Upsert",
            new { Id = id, DisplayName = displayName, Designation = designation, BranchId = branchId, IsActive = isActive, ActorUserId = actorUserId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<long> UpsertCourseAsync(long? id, long? branchId, string courseName, string courseCode, int? durationMonths, decimal? defaultFee, bool isActive, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<long>("dbo.sp_Master_Course_Upsert",
            new { Id = id, BranchId = branchId, CourseName = courseName, CourseCode = courseCode, DurationMonths = durationMonths, DefaultFee = defaultFee, IsActive = isActive, ActorUserId = actorUserId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<long> UpsertBranchAsync(long? id, string branchName, string branchCode, string? address, string? city, string? phone, string? email, bool isActive, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<long>("dbo.sp_Master_Branch_Upsert",
            new { Id = id, BranchName = branchName, BranchCode = branchCode, Address = address, City = city, Phone = phone, Email = email, IsActive = isActive, ActorUserId = actorUserId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<long> UpsertCountryAsync(long? id, string countryName, string? countryCode, bool isDefault, bool isActive, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<long>("dbo.sp_Master_Country_Upsert",
            new { Id = id, CountryName = countryName, CountryCode = countryCode, IsDefault = isDefault, IsActive = isActive, ActorUserId = actorUserId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<long> UpsertStateAsync(long? id, long countryId, string stateName, string? stateCode, bool isActive, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<long>("dbo.sp_Master_State_Upsert",
            new { Id = id, CountryId = countryId, StateName = stateName, StateCode = stateCode, IsActive = isActive, ActorUserId = actorUserId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<long> UpsertDistrictAsync(long? id, long stateId, string districtName, bool isActive, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<long>("dbo.sp_Master_District_Upsert",
            new { Id = id, StateId = stateId, DistrictName = districtName, IsActive = isActive, ActorUserId = actorUserId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<bool> SoftDeleteAsync(string entityType, long id, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.ExecuteScalarAsync<bool>("dbo.sp_Master_SoftDelete",
            new { EntityType = entityType, Id = id, ActorUserId = actorUserId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<SiteAnnouncementRow?> GetSiteAnnouncementAsync()
    {
        using var db = _context.CreateConnection();
        return await db.QueryFirstOrDefaultAsync<SiteAnnouncementRow>("dbo.sp_SiteAnnouncement_Get",
            commandType: CommandType.StoredProcedure);
    }

    public async Task<SiteAnnouncementRow> UpsertSiteAnnouncementAsync(
        string offersText, string notificationsText, string defaultMode, bool isEnabled, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.QuerySingleAsync<SiteAnnouncementRow>("dbo.sp_SiteAnnouncement_Upsert",
            new
            {
                OffersText = offersText,
                NotificationsText = notificationsText,
                DefaultMode = defaultMode,
                IsEnabled = isEnabled,
                ActorUserId = actorUserId
            },
            commandType: CommandType.StoredProcedure);
    }
}
