using Dapper;
using System.Data;

namespace Gyanodaya.Data;

public sealed record StudentRegistrationData(
    long BranchId, long CreatedBy, long CourseId, long? BatchId, string? RegistrationNumber, string Title,
    string ApplicantName, string Relationship, string FatherName, string MotherName,
    string Gender, DateTime DateOfBirth, string RegisteredUnder, string? PasswordHash,
    decimal CourseFee, decimal AdmissionAmount, DateTime AdmissionDate, string Email, string Mobile, string GuardianPhone,
    string ProtectedAadhaar, string LearningMode, string HigherEducation, string Category,
    byte[]? QualificationDocumentData, string? QualificationDocumentContentType,
    byte[]? PhotoData, string? PhotoContentType, byte[]? SignatureData, string? SignatureContentType,
    string Address, string Country, string State, string District, string PinCode, string? SheetNo);

public sealed record StudentRegistrationResult(long StudentId, string AdmissionNumber, string? RegistrationNumber, decimal AdmissionAmount, decimal MonthlyAmount);

public interface IStudentRegistrationRepository
{
    Task<StudentRegistrationResult> RegisterAsync(StudentRegistrationData registration);
}

public sealed class StudentRegistrationRepository : IStudentRegistrationRepository
{
    private readonly DapperContext _context;

    public StudentRegistrationRepository(DapperContext context) => _context = context;

    public async Task<StudentRegistrationResult> RegisterAsync(StudentRegistrationData registration)
    {
        using var db = _context.CreateConnection();
        return await db.QuerySingleAsync<StudentRegistrationResult>("dbo.sp_Student_Register", registration,
            commandType: CommandType.StoredProcedure);
    }
}
