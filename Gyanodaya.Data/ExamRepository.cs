using Dapper;
using System.Data;

namespace Gyanodaya.Data;

public sealed record ExamSummaryRow(
    long ExamId, string Title, string? Description, long? CourseId, string? CourseName, string? CourseCode,
    long? BranchId, string? BranchName, int DurationMinutes, decimal PassPercentage, bool IsPublished,
    DateTime CreatedAt, int QuestionCount, int TotalMarks, int AttemptCount, int PassedCount);

public sealed record ExamQuestionRow(
    long QuestionId, long ExamId, string QuestionText,
    string OptionA, string OptionB, string OptionC, string OptionD,
    string CorrectOption, int Marks, int SortOrder);

public sealed record ExamAttemptStatusRow(
    long AttemptId, long ExamId, string ExamTitle, long StudentId,
    string AdmissionNumber, string? RegistrationNumber, string StudentName, string? Phone,
    string BranchName, string? CourseName, string? CourseCode,
    string Status, int TotalQuestions, int CorrectAnswers, int TotalMarks, int ObtainedMarks,
    decimal Percentage, bool Passed, DateTime StartedAt, DateTime? SubmittedAt);

public sealed record StudentAvailableExamRow(
    long ExamId, string Title, string? Description, long? CourseId, string? CourseName, string? CourseCode,
    int DurationMinutes, decimal PassPercentage, int QuestionCount, int TotalMarks,
    long? LatestAttemptId, string? LatestStatus, int? LatestObtainedMarks, int? LatestTotalMarks,
    decimal? LatestPercentage, bool? LatestPassed, DateTime? LatestSubmittedAt);

public sealed record StudentExamStartMetaRow(
    long AttemptId, long ExamId, string Title, string? Description,
    int DurationMinutes, decimal PassPercentage, int TotalQuestions, int TotalMarks, DateTime StartedAt);

public sealed record StudentExamQuestionRow(
    long QuestionId, long ExamId, string QuestionText,
    string OptionA, string OptionB, string OptionC, string OptionD,
    int Marks, int SortOrder);

public sealed record StudentExamStartData(
    StudentExamStartMetaRow Attempt,
    IReadOnlyList<StudentExamQuestionRow> Questions);

public sealed record StudentExamResultSummaryRow(
    long AttemptId, long ExamId, string ExamTitle, decimal PassPercentage,
    string Status, int TotalQuestions, int CorrectAnswers, int TotalMarks, int ObtainedMarks,
    decimal Percentage, bool Passed, DateTime StartedAt, DateTime? SubmittedAt);

public sealed record StudentExamResultQuestionRow(
    long QuestionId, string QuestionText,
    string OptionA, string OptionB, string OptionC, string OptionD,
    string CorrectOption, int Marks, string? SelectedOption, bool IsCorrect, int MarksAwarded);

public sealed record StudentExamResultData(
    StudentExamResultSummaryRow Summary,
    IReadOnlyList<StudentExamResultQuestionRow> Breakdown);

public sealed record StudentLoginRow(
    long StudentId, long BranchId, string BranchName, long? CourseId, string? CourseName, string? CourseCode,
    string AdmissionNumber, string? RegistrationNumber, string FullName, string? Email, string? Phone,
    string? PasswordHash, bool IsActive, bool IsDeleted);

public interface IExamRepository
{
    Task<IReadOnlyList<ExamSummaryRow>> GetAllExamsAsync(long userId, long? actorBranchId);
    Task<long> SaveExamAsync(long? examId, string title, string? description, long? courseId, long? branchId, int durationMinutes, decimal passPercentage, bool isPublished, long actorUserId);
    Task DeleteExamAsync(long examId, long actorUserId);
    Task<IReadOnlyList<ExamQuestionRow>> GetQuestionsAsync(long examId);
    Task<long> SaveQuestionAsync(long? questionId, long examId, string questionText, string optionA, string optionB, string optionC, string optionD, string correctOption, int marks);
    Task DeleteQuestionAsync(long questionId);
    Task<IReadOnlyList<ExamAttemptStatusRow>> GetAttemptStatusesAsync(long userId, long? actorBranchId, long? examId, string? search);
    Task SetStudentPasswordAsync(long studentId, string passwordHash, long actorUserId, long? actorBranchId);
    Task<StudentLoginRow?> GetStudentForLoginAsync(string identifier);
    Task<IReadOnlyList<StudentAvailableExamRow>> GetAvailableStudentExamsAsync(long studentId);
    Task<StudentExamStartData> StartStudentExamAsync(long examId, long studentId);
    Task<StudentExamResultData?> SubmitStudentExamAsync(long attemptId, long studentId, string answersJson);
    Task<StudentExamResultData?> GetStudentExamResultAsync(long attemptId, long studentId);
    Task<IReadOnlyList<StudentExamResultSummaryRow>> GetStudentAttemptsAsync(long studentId);
}

public sealed class ExamRepository : IExamRepository
{
    private readonly DapperContext _context;

    public ExamRepository(DapperContext context) => _context = context;

    public async Task<IReadOnlyList<ExamSummaryRow>> GetAllExamsAsync(long userId, long? actorBranchId)
    {
        using var db = _context.CreateConnection();
        var rows = await db.QueryAsync<ExamSummaryRow>("dbo.sp_Exam_GetAll",
            new { UserId = userId, ActorBranchId = actorBranchId }, commandType: CommandType.StoredProcedure);
        return rows.ToList();
    }

    public async Task<long> SaveExamAsync(long? examId, string title, string? description, long? courseId, long? branchId, int durationMinutes, decimal passPercentage, bool isPublished, long actorUserId)
    {
        using var db = _context.CreateConnection();
        return await db.QuerySingleAsync<long>("dbo.sp_Exam_Save",
            new
            {
                ExamId = examId,
                Title = title,
                Description = description,
                CourseId = courseId,
                BranchId = branchId,
                DurationMinutes = durationMinutes,
                PassPercentage = passPercentage,
                IsPublished = isPublished,
                ActorUserId = actorUserId
            },
            commandType: CommandType.StoredProcedure);
    }

    public async Task DeleteExamAsync(long examId, long actorUserId)
    {
        using var db = _context.CreateConnection();
        await db.ExecuteAsync("dbo.sp_Exam_Delete",
            new { ExamId = examId, ActorUserId = actorUserId }, commandType: CommandType.StoredProcedure);
    }

    public async Task<IReadOnlyList<ExamQuestionRow>> GetQuestionsAsync(long examId)
    {
        using var db = _context.CreateConnection();
        var rows = await db.QueryAsync<ExamQuestionRow>("dbo.sp_Exam_GetQuestions",
            new { ExamId = examId }, commandType: CommandType.StoredProcedure);
        return rows.ToList();
    }

    public async Task<long> SaveQuestionAsync(long? questionId, long examId, string questionText, string optionA, string optionB, string optionC, string optionD, string correctOption, int marks)
    {
        using var db = _context.CreateConnection();
        return await db.QuerySingleAsync<long>("dbo.sp_Exam_SaveQuestion",
            new
            {
                QuestionId = questionId,
                ExamId = examId,
                QuestionText = questionText,
                OptionA = optionA,
                OptionB = optionB,
                OptionC = optionC,
                OptionD = optionD,
                CorrectOption = correctOption,
                Marks = marks
            },
            commandType: CommandType.StoredProcedure);
    }

    public async Task DeleteQuestionAsync(long questionId)
    {
        using var db = _context.CreateConnection();
        await db.ExecuteAsync("dbo.sp_Exam_DeleteQuestion",
            new { QuestionId = questionId }, commandType: CommandType.StoredProcedure);
    }

    public async Task<IReadOnlyList<ExamAttemptStatusRow>> GetAttemptStatusesAsync(long userId, long? actorBranchId, long? examId, string? search)
    {
        using var db = _context.CreateConnection();
        var rows = await db.QueryAsync<ExamAttemptStatusRow>("dbo.sp_Exam_GetAttemptStatuses",
            new { UserId = userId, ActorBranchId = actorBranchId, ExamId = examId, Search = search },
            commandType: CommandType.StoredProcedure);
        return rows.ToList();
    }

    public async Task SetStudentPasswordAsync(long studentId, string passwordHash, long actorUserId, long? actorBranchId)
    {
        using var db = _context.CreateConnection();
        await db.ExecuteAsync("dbo.sp_Student_SetPassword",
            new { StudentId = studentId, PasswordHash = passwordHash, ActorUserId = actorUserId, ActorBranchId = actorBranchId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<StudentLoginRow?> GetStudentForLoginAsync(string identifier)
    {
        using var db = _context.CreateConnection();
        return await db.QueryFirstOrDefaultAsync<StudentLoginRow>("dbo.sp_Student_GetForLogin",
            new { Identifier = identifier }, commandType: CommandType.StoredProcedure);
    }

    public async Task<IReadOnlyList<StudentAvailableExamRow>> GetAvailableStudentExamsAsync(long studentId)
    {
        using var db = _context.CreateConnection();
        var rows = await db.QueryAsync<StudentAvailableExamRow>("dbo.sp_StudentExam_GetAvailable",
            new { StudentId = studentId }, commandType: CommandType.StoredProcedure);
        return rows.ToList();
    }

    public async Task<StudentExamStartData> StartStudentExamAsync(long examId, long studentId)
    {
        using var db = _context.CreateConnection();
        using var grid = await db.QueryMultipleAsync("dbo.sp_StudentExam_Start",
            new { ExamId = examId, StudentId = studentId }, commandType: CommandType.StoredProcedure);
        var attempt = await grid.ReadSingleAsync<StudentExamStartMetaRow>();
        var questions = (await grid.ReadAsync<StudentExamQuestionRow>()).ToList();
        return new StudentExamStartData(attempt, questions);
    }

    public async Task<StudentExamResultData?> SubmitStudentExamAsync(long attemptId, long studentId, string answersJson)
    {
        using var db = _context.CreateConnection();
        using var grid = await db.QueryMultipleAsync("dbo.sp_StudentExam_Submit",
            new { AttemptId = attemptId, StudentId = studentId, AnswersJson = answersJson },
            commandType: CommandType.StoredProcedure);
        var summary = await grid.ReadFirstOrDefaultAsync<StudentExamResultSummaryRow>();
        if (summary is null) return null;
        var breakdown = (await grid.ReadAsync<StudentExamResultQuestionRow>()).ToList();
        return new StudentExamResultData(summary, breakdown);
    }

    public async Task<StudentExamResultData?> GetStudentExamResultAsync(long attemptId, long studentId)
    {
        using var db = _context.CreateConnection();
        using var grid = await db.QueryMultipleAsync("dbo.sp_StudentExam_GetResult",
            new { AttemptId = attemptId, StudentId = studentId }, commandType: CommandType.StoredProcedure);
        var summary = await grid.ReadFirstOrDefaultAsync<StudentExamResultSummaryRow>();
        if (summary is null) return null;
        var breakdown = (await grid.ReadAsync<StudentExamResultQuestionRow>()).ToList();
        return new StudentExamResultData(summary, breakdown);
    }

    public async Task<IReadOnlyList<StudentExamResultSummaryRow>> GetStudentAttemptsAsync(long studentId)
    {
        using var db = _context.CreateConnection();
        var rows = await db.QueryAsync<StudentExamResultSummaryRow>("dbo.sp_StudentExam_GetMyAttempts",
            new { StudentId = studentId }, commandType: CommandType.StoredProcedure);
        return rows.ToList();
    }
}
