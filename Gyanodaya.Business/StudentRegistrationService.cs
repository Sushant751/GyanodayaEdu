using Gyanodaya.Data;
using Microsoft.AspNetCore.DataProtection;
using Microsoft.AspNetCore.Identity;

namespace Gyanodaya.Business;

public sealed record StudentRegistrationRequest(
    long BranchId, long CreatedBy, long CourseId, long? BatchId, string? RegistrationNumber, string Title,
    string ApplicantName, string Relationship, string FatherName, string MotherName,
    string Gender, DateTime DateOfBirth, string RegisteredUnder, string? Password,
    decimal CourseFee, decimal AdmissionAmount, DateTime AdmissionDate, string Email, string Mobile, string GuardianPhone,
    string AadhaarNumber, string LearningMode, string HigherEducation, string Category,
    byte[]? QualificationDocumentData, string? QualificationDocumentContentType,
    byte[]? PhotoData, string? PhotoContentType, byte[]? SignatureData, string? SignatureContentType,
    string Address, string Country, string State, string District, string PinCode, string? SheetNo);

public sealed record StudentRegistrationResponse(long StudentId, string AdmissionNumber, string? RegistrationNumber, decimal AdmissionAmount, decimal MonthlyAmount);

public interface IStudentRegistrationService
{
    Task<StudentRegistrationResponse> RegisterAsync(StudentRegistrationRequest request);
}

public sealed class StudentRegistrationService : IStudentRegistrationService
{
    private readonly IStudentRegistrationRepository _repository;
    private readonly IDataProtector _aadhaarProtector;

    public StudentRegistrationService(IStudentRegistrationRepository repository, IDataProtectionProvider protectionProvider)
    {
        _repository = repository;
        _aadhaarProtector = protectionProvider.CreateProtector("Gyanodaya.Student.Aadhaar.v1");
    }

    public async Task<StudentRegistrationResponse> RegisterAsync(StudentRegistrationRequest request)
    {
        var passwordHash = string.IsNullOrWhiteSpace(request.Password)
            ? null
            : new PasswordHasher<object>().HashPassword(new object(), request.Password);
        var protectedAadhaar = _aadhaarProtector.Protect(request.AadhaarNumber);
        var registration = new StudentRegistrationData(
            request.BranchId, request.CreatedBy, request.CourseId, request.BatchId, request.RegistrationNumber, request.Title,
            request.ApplicantName, request.Relationship, request.FatherName, request.MotherName,
            request.Gender, request.DateOfBirth, request.RegisteredUnder, passwordHash,
            request.CourseFee, request.AdmissionAmount, request.AdmissionDate, request.Email, request.Mobile, request.GuardianPhone,
            protectedAadhaar, request.LearningMode, request.HigherEducation, request.Category,
            ProtectFile(request.QualificationDocumentData), request.QualificationDocumentContentType,
            ProtectFile(request.PhotoData), request.PhotoContentType,
            ProtectFile(request.SignatureData), request.SignatureContentType,
            request.Address, string.IsNullOrWhiteSpace(request.Country) ? "India" : request.Country,
            request.State, request.District, request.PinCode, request.SheetNo);
        var result = await _repository.RegisterAsync(registration);
        return new StudentRegistrationResponse(result.StudentId, result.AdmissionNumber, result.RegistrationNumber, result.AdmissionAmount, result.MonthlyAmount);
    }

    private byte[]? ProtectFile(byte[]? file) => file is null ? null : _aadhaarProtector.Protect(file);
}
