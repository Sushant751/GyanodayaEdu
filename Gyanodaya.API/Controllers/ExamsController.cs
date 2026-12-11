using Gyanodaya.Business;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Data.SqlClient;
using System.Security.Claims;

namespace Gyanodaya.API.Controllers;

[ApiController]
[Authorize]
public sealed class ExamsController : ControllerBase
{
    private readonly IExamService _exams;
    private readonly IRoleManagementService _authorization;

    public ExamsController(IExamService exams, IRoleManagementService authorization)
    {
        _exams = exams;
        _authorization = authorization;
    }

    // ==================== ADMIN / STAFF ENDPOINTS ====================

    [HttpGet("api/v1/exams")]
    public async Task<IActionResult> GetAllExams()
    {
        if (!await HasStaffExamAccessAsync("View")) return Forbid();
        return Ok(await _exams.GetAllExamsAsync(CurrentUserId(), CurrentBranchId()));
    }

    [HttpPost("api/v1/exams")]
    public async Task<IActionResult> SaveExam([FromBody] SaveExamRequest request)
    {
        if (!await HasStaffExamAccessAsync("Add") && !await HasStaffExamAccessAsync("Edit")) return Forbid();
        if (string.IsNullOrWhiteSpace(request.Title))
            return BadRequest(new { message = "Exam title is required." });

        var isSuperAdmin = await _authorization.IsSuperAdminAsync(CurrentUserId());
        var effectiveBranchId = isSuperAdmin ? request.BranchId : (request.BranchId ?? CurrentBranchId());
        var normalized = request with { BranchId = effectiveBranchId };
        var examId = await _exams.SaveExamAsync(normalized, CurrentUserId());
        return Ok(new { examId, message = request.ExamId > 0 ? "Exam updated." : "Exam created." });
    }

    [HttpDelete("api/v1/exams/{examId:long}")]
    public async Task<IActionResult> DeleteExam(long examId)
    {
        if (!await HasStaffExamAccessAsync("Delete")) return Forbid();
        await _exams.DeleteExamAsync(examId, CurrentUserId());
        return Ok(new { message = "Exam deleted." });
    }

    [HttpGet("api/v1/exams/{examId:long}/questions")]
    public async Task<IActionResult> GetQuestions(long examId)
    {
        if (!await HasStaffExamAccessAsync("View")) return Forbid();
        return Ok(await _exams.GetQuestionsAsync(examId));
    }

    [HttpPost("api/v1/exams/{examId:long}/questions")]
    public async Task<IActionResult> SaveQuestion(long examId, [FromBody] SaveQuestionRequest request)
    {
        if (!await HasStaffExamAccessAsync("Add") && !await HasStaffExamAccessAsync("Edit")) return Forbid();
        if (string.IsNullOrWhiteSpace(request.QuestionText) ||
            string.IsNullOrWhiteSpace(request.OptionA) ||
            string.IsNullOrWhiteSpace(request.OptionB) ||
            string.IsNullOrWhiteSpace(request.OptionC) ||
            string.IsNullOrWhiteSpace(request.OptionD))
            return BadRequest(new { message = "Question text and all four options (A, B, C, D) are required." });

        try
        {
            var questionId = await _exams.SaveQuestionAsync(examId, request);
            return Ok(new { questionId, message = request.QuestionId > 0 ? "Question updated." : "Question added." });
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return BadRequest(new { message = ex.Message });
        }
    }

    [HttpDelete("api/v1/exams/questions/{questionId:long}")]
    public async Task<IActionResult> DeleteQuestion(long questionId)
    {
        if (!await HasStaffExamAccessAsync("Delete")) return Forbid();
        await _exams.DeleteQuestionAsync(questionId);
        return Ok(new { message = "Question removed." });
    }

    [HttpGet("api/v1/exams/statuses")]
    public async Task<IActionResult> GetAttemptStatuses([FromQuery] long? examId = null, [FromQuery] string? search = null)
    {
        if (!await HasStaffExamAccessAsync("View")) return Forbid();
        return Ok(await _exams.GetAttemptStatusesAsync(CurrentUserId(), CurrentBranchId(), examId, search));
    }

    [HttpPost("api/v1/exams/students/{studentId:long}/password")]
    public async Task<IActionResult> SetStudentPassword(long studentId, [FromBody] SetStudentPasswordRequest request)
    {
        if (!await HasStaffExamAccessAsync("Edit") && !await HasStaffExamAccessAsync("Add")) return Forbid();
        if (string.IsNullOrWhiteSpace(request.Password) || request.Password.Trim().Length < 6)
            return BadRequest(new { message = "Password must be at least 6 characters." });

        try
        {
            await _exams.SetStudentPasswordAsync(studentId, request.Password.Trim(), CurrentUserId(), CurrentBranchId());
            return Ok(new { message = "Student exam login password updated." });
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return BadRequest(new { message = ex.Message });
        }
    }

    // ==================== STUDENT PORTAL ENDPOINTS ====================

    [HttpGet("api/v1/student-exams")]
    public async Task<IActionResult> GetAvailableStudentExams()
    {
        var studentId = CurrentStudentId();
        if (studentId is null) return Forbid();
        return Ok(await _exams.GetAvailableStudentExamsAsync(studentId.Value));
    }

    [HttpPost("api/v1/student-exams/{examId:long}/start")]
    public async Task<IActionResult> StartStudentExam(long examId)
    {
        var studentId = CurrentStudentId();
        if (studentId is null) return Forbid();
        try
        {
            return Ok(await _exams.StartStudentExamAsync(examId, studentId.Value));
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return BadRequest(new { message = ex.Message });
        }
    }

    [HttpPost("api/v1/student-exams/attempts/{attemptId:long}/submit")]
    public async Task<IActionResult> SubmitStudentExam(long attemptId, [FromBody] SubmitExamRequest request)
    {
        var studentId = CurrentStudentId();
        if (studentId is null) return Forbid();
        try
        {
            var result = await _exams.SubmitStudentExamAsync(attemptId, studentId.Value, request);
            return result is null ? NotFound(new { message = "Attempt not found." }) : Ok(result);
        }
        catch (SqlException ex) when (ex.Number is >= 50000 and <= 50099)
        {
            return BadRequest(new { message = ex.Message });
        }
    }

    [HttpGet("api/v1/student-exams/attempts/{attemptId:long}/result")]
    public async Task<IActionResult> GetStudentExamResult(long attemptId)
    {
        var studentId = CurrentStudentId();
        if (studentId is null) return Forbid();
        var result = await _exams.GetStudentExamResultAsync(attemptId, studentId.Value);
        return result is null ? NotFound(new { message = "Result not found." }) : Ok(result);
    }

    [HttpGet("api/v1/student-exams/my-attempts")]
    public async Task<IActionResult> GetMyAttempts()
    {
        var studentId = CurrentStudentId();
        if (studentId is null) return Forbid();
        return Ok(await _exams.GetStudentAttemptsAsync(studentId.Value));
    }

    private async Task<bool> HasStaffExamAccessAsync(string action)
    {
        if (string.Equals(User.FindFirstValue("account_type"), "student", StringComparison.OrdinalIgnoreCase))
            return false;
        return await _authorization.HasPermissionAsync(CurrentUserId(), CurrentBranchId(), "/exams", action);
    }

    private long CurrentUserId()
    {
        var value = User.FindFirstValue("sub") ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return long.TryParse(value, out var userId)
            ? userId
            : throw new UnauthorizedAccessException("Authenticated user identifier is missing.");
    }

    private long? CurrentStudentId()
    {
        if (!string.Equals(User.FindFirstValue("account_type"), "student", StringComparison.OrdinalIgnoreCase))
            return null;
        return long.TryParse(User.FindFirstValue("student_id"), out var sid) ? sid : null;
    }

    private long? CurrentBranchId() =>
        long.TryParse(User.FindFirstValue("branch_id"), out var branchId) ? branchId : null;
}
