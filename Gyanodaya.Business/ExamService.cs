using Gyanodaya.Data;
using Microsoft.AspNetCore.Identity;
using Microsoft.Extensions.Configuration;
using Microsoft.IdentityModel.Tokens;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using System.Text.Json;

namespace Gyanodaya.Business;

public sealed record SaveExamRequest(
    long? ExamId, string Title, string? Description, long? CourseId, long? BranchId,
    int DurationMinutes, decimal PassPercentage, bool IsPublished);

public sealed record SaveQuestionRequest(
    long? QuestionId, string QuestionText,
    string OptionA, string OptionB, string OptionC, string OptionD,
    string CorrectOption, int Marks);

public sealed record StudentAnswerSubmission(long QuestionId, string? SelectedOption);
public sealed record SubmitExamRequest(IReadOnlyList<StudentAnswerSubmission> Answers);
public sealed record SetStudentPasswordRequest(string Password);

public sealed record StudentLoginRequest(string Identifier, string Password);
public sealed record StudentLoginResponse(
    string AccessToken, DateTime ExpiresAt,
    long StudentId, string FullName, string AdmissionNumber, string? RegistrationNumber,
    long BranchId, string BranchName, long? CourseId, string? CourseName,
    IReadOnlyList<string> Roles,
    IReadOnlyDictionary<string, IReadOnlyList<string>> Permissions);

public interface IExamService
{
    Task<IReadOnlyList<ExamSummaryRow>> GetAllExamsAsync(long userId, long? actorBranchId);
    Task<long> SaveExamAsync(SaveExamRequest request, long actorUserId);
    Task DeleteExamAsync(long examId, long actorUserId);
    Task<IReadOnlyList<ExamQuestionRow>> GetQuestionsAsync(long examId);
    Task<long> SaveQuestionAsync(long examId, SaveQuestionRequest request);
    Task DeleteQuestionAsync(long questionId);
    Task<IReadOnlyList<ExamAttemptStatusRow>> GetAttemptStatusesAsync(long userId, long? actorBranchId, long? examId, string? search);
    Task SetStudentPasswordAsync(long studentId, string newPassword, long actorUserId, long? actorBranchId);
    Task<(StudentLoginResponse? Response, string? Error)> StudentLoginAsync(StudentLoginRequest request);
    Task<IReadOnlyList<StudentAvailableExamRow>> GetAvailableStudentExamsAsync(long studentId);
    Task<StudentExamStartData> StartStudentExamAsync(long examId, long studentId);
    Task<StudentExamResultData?> SubmitStudentExamAsync(long attemptId, long studentId, SubmitExamRequest request);
    Task<StudentExamResultData?> GetStudentExamResultAsync(long attemptId, long studentId);
    Task<IReadOnlyList<StudentExamResultSummaryRow>> GetStudentAttemptsAsync(long studentId);
}

public sealed class ExamService : IExamService
{
    private readonly IExamRepository _repository;
    private readonly IConfiguration _configuration;

    public ExamService(IExamRepository repository, IConfiguration configuration)
    {
        _repository = repository;
        _configuration = configuration;
    }

    public Task<IReadOnlyList<ExamSummaryRow>> GetAllExamsAsync(long userId, long? actorBranchId) =>
        _repository.GetAllExamsAsync(userId, actorBranchId);

    public Task<long> SaveExamAsync(SaveExamRequest request, long actorUserId) =>
        _repository.SaveExamAsync(
            request.ExamId, request.Title, request.Description, request.CourseId, request.BranchId,
            request.DurationMinutes, request.PassPercentage, request.IsPublished, actorUserId);

    public Task DeleteExamAsync(long examId, long actorUserId) =>
        _repository.DeleteExamAsync(examId, actorUserId);

    public Task<IReadOnlyList<ExamQuestionRow>> GetQuestionsAsync(long examId) =>
        _repository.GetQuestionsAsync(examId);

    public Task<long> SaveQuestionAsync(long examId, SaveQuestionRequest request) =>
        _repository.SaveQuestionAsync(
            request.QuestionId, examId, request.QuestionText,
            request.OptionA, request.OptionB, request.OptionC, request.OptionD,
            request.CorrectOption, request.Marks);

    public Task DeleteQuestionAsync(long questionId) =>
        _repository.DeleteQuestionAsync(questionId);

    public Task<IReadOnlyList<ExamAttemptStatusRow>> GetAttemptStatusesAsync(long userId, long? actorBranchId, long? examId, string? search) =>
        _repository.GetAttemptStatusesAsync(userId, actorBranchId, examId, search);

    public Task SetStudentPasswordAsync(long studentId, string newPassword, long actorUserId, long? actorBranchId)
    {
        var hash = new PasswordHasher<object>().HashPassword(new object(), newPassword);
        return _repository.SetStudentPasswordAsync(studentId, hash, actorUserId, actorBranchId);
    }

    public async Task<(StudentLoginResponse? Response, string? Error)> StudentLoginAsync(StudentLoginRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.Identifier) || string.IsNullOrWhiteSpace(request.Password))
            return (null, "Enter your Admission No. / Redg No. / Email / Mobile and password.");

        var student = await _repository.GetStudentForLoginAsync(request.Identifier.Trim());
        if (student is null || !student.IsActive || student.IsDeleted)
            return (null, "Invalid student credentials.");

        if (string.IsNullOrWhiteSpace(student.PasswordHash))
            return (null, "Exam portal password is not set for this student yet. Ask your branch admin to set it.");

        var hasher = new PasswordHasher<object>();
        var verified = hasher.VerifyHashedPassword(new object(), student.PasswordHash, request.Password);
        if (verified == PasswordVerificationResult.Failed)
            return (null, "Invalid student credentials.");

        var expires = DateTime.UtcNow.AddMinutes(
            int.TryParse(_configuration["Jwt:AccessTokenMinutes"], out var minutes) ? minutes : 480);

        var claims = new List<Claim>
        {
            new(JwtRegisteredClaimNames.Sub, student.StudentId.ToString()),
            new("student_id", student.StudentId.ToString()),
            new("account_type", "student"),
            new("full_name", student.FullName),
            new("branch_id", student.BranchId.ToString()),
            new("admission_no", student.AdmissionNumber)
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

        var roles = new List<string> { "Student" };
        var permissions = new Dictionary<string, IReadOnlyList<string>>
        {
            ["/student-exams"] = new List<string> { "View", "Add" }
        };

        return (new StudentLoginResponse(
            accessToken, expires,
            student.StudentId, student.FullName, student.AdmissionNumber, student.RegistrationNumber,
            student.BranchId, student.BranchName, student.CourseId, student.CourseName,
            roles, permissions), null);
    }

    public Task<IReadOnlyList<StudentAvailableExamRow>> GetAvailableStudentExamsAsync(long studentId) =>
        _repository.GetAvailableStudentExamsAsync(studentId);

    public Task<StudentExamStartData> StartStudentExamAsync(long examId, long studentId) =>
        _repository.StartStudentExamAsync(examId, studentId);

    public Task<StudentExamResultData?> SubmitStudentExamAsync(long attemptId, long studentId, SubmitExamRequest request)
    {
        var json = JsonSerializer.Serialize(
            request.Answers ?? [],
            new JsonSerializerOptions { PropertyNamingPolicy = JsonNamingPolicy.CamelCase });
        return _repository.SubmitStudentExamAsync(attemptId, studentId, json);
    }

    public Task<StudentExamResultData?> GetStudentExamResultAsync(long attemptId, long studentId) =>
        _repository.GetStudentExamResultAsync(attemptId, studentId);

    public Task<IReadOnlyList<StudentExamResultSummaryRow>> GetStudentAttemptsAsync(long studentId) =>
        _repository.GetStudentAttemptsAsync(studentId);
}
