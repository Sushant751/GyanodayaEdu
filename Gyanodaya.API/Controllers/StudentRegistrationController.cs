using Gyanodaya.Business;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Data.SqlClient;
using System.Security.Claims;
using System.Text.RegularExpressions;

namespace Gyanodaya.API.Controllers;

public sealed class StudentRegistrationForm
{
    public string? RegistrationNumber { get; set; }
    public string Title { get; set; } = "";
    public string ApplicantName { get; set; } = "";
    public string Relationship { get; set; } = "";
    public string FatherName { get; set; } = "";
    public string MotherName { get; set; } = "";
    public string Gender { get; set; } = "";
    public DateTime DateOfBirth { get; set; }
    public string RegisteredUnder { get; set; } = "";
    public string? Password { get; set; }
    public long CourseId { get; set; }
    public long? BatchId { get; set; }
    public decimal Fees { get; set; }
    public decimal AdmissionAmount { get; set; }
    public DateTime DateOfAdmission { get; set; }
    public string Email { get; set; } = "";
    public string Mobile { get; set; } = "";
    public string GuardianPhone { get; set; } = "";
    public string AadhaarNumber { get; set; } = "";
    public string LearningMode { get; set; } = "";
    public string HigherEducation { get; set; } = "";
    public string Category { get; set; } = "";
    public string Address { get; set; } = "";
    public string Country { get; set; } = "India";
    public string State { get; set; } = "";
    public string District { get; set; } = "";
    public string PinCode { get; set; } = "";
    public long? BranchId { get; set; }
    public string? SheetNo { get; set; }
    public IFormFile? Photo { get; set; }
    public IFormFile? Signature { get; set; }
    public IFormFile? QualificationDocuments { get; set; }
}

[ApiController]
[Authorize]
[Route("api/v1/registrations")]
public sealed class StudentRegistrationController : ControllerBase
{
    private const long PhotoLimit = 2_500_000;
    private const long DocumentLimit = 5_000_000;
    private readonly IStudentRegistrationService _registration;
    private readonly IAcademyReadService _academy;
    private readonly IRoleManagementService _authorization;

    public StudentRegistrationController(
        IStudentRegistrationService registration,
        IAcademyReadService academy,
        IRoleManagementService authorization)
    {
        _registration = registration;
        _academy = academy;
        _authorization = authorization;
    }

    [HttpPost]
    [RequestSizeLimit(12_000_000)]
    public async Task<IActionResult> Register([FromForm] StudentRegistrationForm form)
    {
        if (!await CanAddAsync()) return Forbid();
        var validationError = Validate(form);
        if (validationError is not null)
            return BadRequest(new { message = validationError });
        var uploadError = ValidateUploads(form);
        if (uploadError is not null)
            return BadRequest(new { message = uploadError });

        var userId = CurrentUserId();
        var tokenBranchId = CurrentBranchId();
        var isSuperAdmin = await _authorization.IsSuperAdminAsync(userId);
        var branchId = isSuperAdmin && form.BranchId is > 0 ? form.BranchId : tokenBranchId;
        if (branchId is null)
            return BadRequest(new { message = "Your account must be assigned to a branch before registering students." });

        var courses = await _academy.GetRegistrationCoursesAsync(userId, branchId);
        if (!courses.Any(course => course.CourseId == form.CourseId && (course.BranchId == null || course.BranchId == branchId)))
            return BadRequest(new { message = "Select an active course assigned to the selected branch." });
        if (form.BatchId.HasValue)
        {
            var batches = await _academy.GetBatchesAsync(form.CourseId, userId, branchId);
            if (!batches.Any(batch => batch.BatchId == form.BatchId.Value))
                return BadRequest(new { message = "Select an active batch for the chosen course." });
        }

        var photo = await ReadFileAsync(form.Photo);
        var signature = await ReadFileAsync(form.Signature);
        var documents = await ReadFileAsync(form.QualificationDocuments);

        var request = new StudentRegistrationRequest(
            branchId.Value, userId, form.CourseId, form.BatchId,
            string.IsNullOrWhiteSpace(form.RegistrationNumber) ? null : form.RegistrationNumber.Trim(),
            form.Title.Trim(), form.ApplicantName.Trim(),
            form.Relationship.Trim(), form.FatherName.Trim(), form.MotherName.Trim(), form.Gender.Trim(),
            form.DateOfBirth, form.RegisteredUnder.Trim(),
            string.IsNullOrWhiteSpace(form.Password) ? null : form.Password,
            form.Fees, form.AdmissionAmount, form.DateOfAdmission,
            form.Email.Trim(), form.Mobile.Trim(), form.GuardianPhone.Trim(), form.AadhaarNumber.Trim(),
            form.LearningMode.Trim(), form.HigherEducation.Trim(), form.Category.Trim(),
            documents?.Data, documents?.ContentType, photo?.Data, photo?.ContentType,
            signature?.Data, signature?.ContentType, form.Address.Trim(),
            string.IsNullOrWhiteSpace(form.Country) ? "India" : form.Country.Trim(),
            form.State.Trim(), form.District.Trim(), form.PinCode.Trim(), form.SheetNo?.Trim());

        try
        {
            var result = await _registration.RegisterAsync(request);
            return StatusCode(StatusCodes.Status201Created, result);
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return Conflict(new { message = ex.Message });
        }
    }

    private async Task<bool> CanAddAsync() =>
        await _authorization.HasPermissionAsync(CurrentUserId(), CurrentBranchId(), "/registration", "Add");

    private long CurrentUserId()
    {
        var value = User.FindFirstValue("sub") ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return long.TryParse(value, out var userId)
            ? userId
            : throw new UnauthorizedAccessException("Authenticated user identifier is missing.");
    }

    private long? CurrentBranchId() =>
        long.TryParse(User.FindFirstValue("branch_id"), out var branchId) ? branchId : null;

    private static string? Validate(StudentRegistrationForm form)
    {
        if (string.IsNullOrWhiteSpace(form.Title) || string.IsNullOrWhiteSpace(form.ApplicantName) ||
            string.IsNullOrWhiteSpace(form.Relationship) || string.IsNullOrWhiteSpace(form.FatherName) ||
            string.IsNullOrWhiteSpace(form.MotherName) || string.IsNullOrWhiteSpace(form.Gender) ||
            form.DateOfBirth == default || string.IsNullOrWhiteSpace(form.RegisteredUnder) ||
            form.CourseId <= 0 ||
            form.DateOfAdmission == default || string.IsNullOrWhiteSpace(form.Email) ||
            string.IsNullOrWhiteSpace(form.Mobile) || string.IsNullOrWhiteSpace(form.GuardianPhone) ||
            string.IsNullOrWhiteSpace(form.AadhaarNumber) || string.IsNullOrWhiteSpace(form.LearningMode) ||
            string.IsNullOrWhiteSpace(form.HigherEducation) || string.IsNullOrWhiteSpace(form.Category) ||
            string.IsNullOrWhiteSpace(form.Address) || string.IsNullOrWhiteSpace(form.State) ||
            string.IsNullOrWhiteSpace(form.District) || string.IsNullOrWhiteSpace(form.PinCode))
            return "Complete all required registration fields.";
        if (!string.IsNullOrWhiteSpace(form.RegistrationNumber) && form.RegistrationNumber.Trim().Length > 50)
            return "Registration number (Redg No.) must be 50 characters or fewer.";
        if (form.DateOfBirth.Date >= DateTime.UtcNow.Date)
            return "Date of birth must be in the past.";
        if (!string.IsNullOrWhiteSpace(form.Password) && form.Password.Length < 8)
            return "Password must be at least 8 characters when provided.";
        if (!Regex.IsMatch(form.AadhaarNumber, @"^\d{12}$"))
            return "Aadhaar number must contain 12 digits.";
        if (!Regex.IsMatch(form.Mobile, @"^\+?\d{10,15}$") ||
            !Regex.IsMatch(form.GuardianPhone, @"^\+?\d{10,15}$"))
            return "Enter valid mobile numbers.";
        if (!Regex.IsMatch(form.PinCode, @"^\d{6}$"))
            return "PIN code must contain 6 digits.";
        if (form.Fees < 0)
            return "Fees cannot be negative.";
        if (form.AdmissionAmount < 0)
            return "Admission amount cannot be negative.";
        if (form.AdmissionAmount > form.Fees)
            return "Admission amount cannot exceed total course fee.";
        if (form.QualificationDocuments is null)
            return "Upload the student's qualification documents.";
        return null;
    }

    private static string? ValidateUploads(StudentRegistrationForm form)
    {
        var photoError = ValidateFile(form.Photo, PhotoLimit, ["image/jpeg", "image/png"]);
        if (photoError is not null) return photoError;
        var signatureError = ValidateFile(form.Signature, PhotoLimit, ["image/jpeg", "image/png"]);
        if (signatureError is not null) return signatureError;
        if (form.QualificationDocuments is null)
            return "Upload the student's qualification documents.";
        return ValidateFile(form.QualificationDocuments, DocumentLimit,
            ["application/pdf", "image/jpeg", "image/png"]);
    }

    private static string? ValidateFile(IFormFile? file, long maxSize, string[] allowedTypes)
    {
        if (file is null || file.Length == 0) return null;
        if (file.Length > maxSize)
            return $"File '{file.FileName}' exceeds the upload size limit.";
        if (!allowedTypes.Contains(file.ContentType, StringComparer.OrdinalIgnoreCase))
            return $"File '{file.FileName}' has an unsupported content type.";
        return null;
    }

    private static async Task<UploadedFile?> ReadFileAsync(IFormFile? file)
    {
        if (file is null || file.Length == 0) return null;
        await using var stream = file.OpenReadStream();
        using var buffer = new MemoryStream();
        await stream.CopyToAsync(buffer);
        return new UploadedFile(buffer.ToArray(), file.ContentType);
    }

    private sealed record UploadedFile(byte[] Data, string ContentType);
}
