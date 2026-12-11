import { useCallback, useEffect, useState } from 'react'

const EMPTY_EXAM = {
  examId: null,
  title: '',
  description: '',
  courseId: '',
  branchId: '',
  durationMinutes: 30,
  passPercentage: 40,
  isPublished: true,
}

const EMPTY_QUESTION = {
  questionId: null,
  questionText: '',
  optionA: '',
  optionB: '',
  optionC: '',
  optionD: '',
  correctOption: 'A',
  marks: 1,
}

export function AdminExamsPage({ token, user, permissions = [], getApiData, requestJson }) {
  const [tab, setTab] = useState('exams')
  const [exams, setExams] = useState([])
  const [options, setOptions] = useState({ courses: [], branches: [] })
  const [examForm, setExamForm] = useState(EMPTY_EXAM)
  const [selectedExamId, setSelectedExamId] = useState('')
  const [questions, setQuestions] = useState([])
  const [questionForm, setQuestionForm] = useState(EMPTY_QUESTION)
  const [statuses, setStatuses] = useState([])
  const [statusExamFilter, setStatusExamFilter] = useState('')
  const [statusSearch, setStatusSearch] = useState('')
  const [studentsForPwd, setStudentsForPwd] = useState([])
  const [pwdStudentId, setPwdStudentId] = useState('')
  const [pwdValue, setPwdValue] = useState('')
  const [busy, setBusy] = useState(false)
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState('')
  const [success, setSuccess] = useState('')

  const isGlobal = user?.roles?.some((r) => r === 'Super Admin' || r === 'Admin') ?? false
  const canWrite = permissions.includes('Add') || permissions.includes('Edit')
  const canDelete = permissions.includes('Delete')

  const loadExams = useCallback(async () => {
    setLoading(true)
    setError('')
    try {
      const list = await getApiData(token, '/api/v1/exams')
      setExams(list || [])
      if ((list || []).length > 0) {
        setSelectedExamId((prev) => prev || String(list[0].examId))
      }
    } catch (err) {
      setError(err.message || 'Could not load exams.')
    } finally {
      setLoading(false)
    }
  }, [token, getApiData])

  const loadQuestions = useCallback(async (examId) => {
    if (!examId) {
      setQuestions([])
      return
    }
    try {
      const list = await getApiData(token, `/api/v1/exams/${examId}/questions`)
      setQuestions(list || [])
    } catch (err) {
      setError(err.message || 'Could not load exam questions.')
    }
  }, [token, getApiData])

  const loadStatuses = useCallback(async () => {
    try {
      const qs = new URLSearchParams()
      if (statusExamFilter) qs.set('examId', statusExamFilter)
      if (statusSearch.trim()) qs.set('search', statusSearch.trim())
      const list = await getApiData(token, `/api/v1/exams/statuses?${qs.toString()}`)
      setStatuses(list || [])
    } catch (err) {
      setError(err.message || 'Could not load student exam statuses.')
    }
  }, [token, getApiData, statusExamFilter, statusSearch])

  useEffect(() => {
    let active = true
    Promise.all([
      getApiData(token, '/api/v1/masters/registration-options').catch(() => null),
      getApiData(token, '/api/v1/students?page=1&pageSize=100').catch(() => null),
    ]).then(([opt, stu]) => {
      if (!active) return
      if (opt) setOptions({ courses: opt.courses || [], branches: opt.branches || [] })
      if (stu?.items) setStudentsForPwd(stu.items)
      loadExams()
    })
    return () => { active = false }
  }, [token, getApiData, loadExams])

  useEffect(() => {
    let active = true
    Promise.resolve().then(() => {
      if (!active) return
      if (tab === 'questions' && selectedExamId) {
        loadQuestions(selectedExamId)
      } else if (tab === 'statuses') {
        loadStatuses()
      }
    })
    return () => { active = false }
  }, [tab, selectedExamId, loadQuestions, loadStatuses])

  async function saveExam(event) {
    event.preventDefault()
    setBusy(true)
    setError('')
    setSuccess('')
    try {
      const payload = {
        examId: examForm.examId || null,
        title: examForm.title.trim(),
        description: examForm.description.trim() || null,
        courseId: examForm.courseId ? Number(examForm.courseId) : null,
        branchId: examForm.branchId ? Number(examForm.branchId) : null,
        durationMinutes: Number(examForm.durationMinutes) || 30,
        passPercentage: Number(examForm.passPercentage) || 40,
        isPublished: Boolean(examForm.isPublished),
      }
      const res = await requestJson(token, '/api/v1/exams', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      })
      setSuccess(res?.message || 'Exam saved.')
      setExamForm(EMPTY_EXAM)
      if (res?.examId) setSelectedExamId(String(res.examId))
      await loadExams()
    } catch (err) {
      setError(err.message || 'Could not save exam.')
    } finally {
      setBusy(false)
    }
  }

  async function togglePublish(exam) {
    setBusy(true)
    setError('')
    try {
      await requestJson(token, '/api/v1/exams', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          examId: exam.examId,
          title: exam.title,
          description: exam.description,
          courseId: exam.courseId,
          branchId: exam.branchId,
          durationMinutes: exam.durationMinutes,
          passPercentage: exam.passPercentage,
          isPublished: !exam.isPublished,
        }),
      })
      setSuccess(!exam.isPublished ? `Published "${exam.title}".` : `Moved "${exam.title}" to Draft.`)
      await loadExams()
    } catch (err) {
      setError(err.message || 'Could not update exam status.')
    } finally {
      setBusy(false)
    }
  }

  async function deleteExam(examId) {
    if (!window.confirm('Delete this exam?')) return
    setBusy(true)
    setError('')
    try {
      await requestJson(token, `/api/v1/exams/${examId}`, { method: 'DELETE' })
      setSuccess('Exam deleted.')
      if (String(examId) === String(selectedExamId)) setSelectedExamId('')
      await loadExams()
    } catch (err) {
      setError(err.message || 'Could not delete exam.')
    } finally {
      setBusy(false)
    }
  }

  async function saveQuestion(event) {
    event.preventDefault()
    if (!selectedExamId) {
      setError('Select an exam first.')
      return
    }
    setBusy(true)
    setError('')
    setSuccess('')
    try {
      const res = await requestJson(token, `/api/v1/exams/${selectedExamId}/questions`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          questionId: questionForm.questionId || null,
          questionText: questionForm.questionText.trim(),
          optionA: questionForm.optionA.trim(),
          optionB: questionForm.optionB.trim(),
          optionC: questionForm.optionC.trim(),
          optionD: questionForm.optionD.trim(),
          correctOption: questionForm.correctOption,
          marks: Number(questionForm.marks) || 1,
        }),
      })
      setSuccess(res?.message || 'Question saved.')
      setQuestionForm(EMPTY_QUESTION)
      await loadQuestions(selectedExamId)
      await loadExams()
    } catch (err) {
      setError(err.message || 'Could not save question.')
    } finally {
      setBusy(false)
    }
  }

  async function deleteQuestion(questionId) {
    setBusy(true)
    setError('')
    try {
      await requestJson(token, `/api/v1/exams/questions/${questionId}`, { method: 'DELETE' })
      setSuccess('Question removed.')
      await loadQuestions(selectedExamId)
      await loadExams()
    } catch (err) {
      setError(err.message || 'Could not delete question.')
    } finally {
      setBusy(false)
    }
  }

  async function handleSetStudentPassword(event) {
    event.preventDefault()
    if (!pwdStudentId || pwdValue.trim().length < 6) {
      setError('Select a student and enter a password of at least 6 characters.')
      return
    }
    setBusy(true)
    setError('')
    setSuccess('')
    try {
      const res = await requestJson(token, `/api/v1/exams/students/${pwdStudentId}/password`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ password: pwdValue.trim() }),
      })
      setSuccess(res?.message || 'Student exam login password updated.')
      setPwdValue('')
    } catch (err) {
      setError(err.message || 'Could not update student password.')
    } finally {
      setBusy(false)
    }
  }

  return (
    <section className="panel module-panel">
      <div className="enquiry-toolbar">
        <div className="enquiry-toolbar-left">
          <div>
            <small>Online MCQ examination &amp; results</small>
            <h2>Exam Management</h2>
          </div>
          <div className="rbac-tabs cert-subtabs" role="tablist" aria-label="Exam sections">
            <button type="button" role="tab" aria-selected={tab === 'exams'} className={tab === 'exams' ? 'active' : ''}
              onClick={() => { setTab('exams'); setError(''); setSuccess('') }}>
              Exams ({exams.length})
            </button>
            <button type="button" role="tab" aria-selected={tab === 'questions'} className={tab === 'questions' ? 'active' : ''}
              onClick={() => { setTab('questions'); setError(''); setSuccess('') }}>
              MCQ Questions
            </button>
            <button type="button" role="tab" aria-selected={tab === 'statuses'} className={tab === 'statuses' ? 'active' : ''}
              onClick={() => { setTab('statuses'); setError(''); setSuccess('') }}>
              Student Status &amp; Scores
            </button>
          </div>
        </div>
      </div>

      {error && <div className="login-error" role="alert">{error}</div>}
      {success && <div className="registration-success" role="status">{success}</div>}

      {tab === 'exams' && (
        <div className="exam-admin-layout">
          {canWrite && (
            <form className="exam-form-card" onSubmit={saveExam}>
              <h3>{examForm.examId ? 'Edit Exam' : 'Create New Exam'}</h3>
              <div className="exam-form-grid">
                <label className="wide">Exam Title <b>*</b>
                  <input required maxLength={200} placeholder="e.g. ADCA Fundamentals Test 1"
                    value={examForm.title} onChange={(e) => setExamForm((p) => ({ ...p, title: e.target.value }))} />
                </label>
                <label>Course <small>(blank = All)</small>
                  <select value={examForm.courseId} onChange={(e) => setExamForm((p) => ({ ...p, courseId: e.target.value }))}>
                    <option value="">All Courses</option>
                    {options.courses.map((c) => (
                      <option key={c.courseId} value={c.courseId}>{c.courseName} ({c.courseCode})</option>
                    ))}
                  </select>
                </label>
                <label>Branch <small>(blank = All)</small>
                  <select value={examForm.branchId} disabled={!isGlobal && Boolean(user?.branchId)}
                    onChange={(e) => setExamForm((p) => ({ ...p, branchId: e.target.value }))}>
                    {isGlobal && <option value="">All Branches</option>}
                    {options.branches.map((b) => (
                      <option key={b.branchId} value={b.branchId}>{b.branchName} ({b.branchCode})</option>
                    ))}
                  </select>
                </label>
                <label>Duration (Minutes)
                  <input type="number" min={1} max={300} required value={examForm.durationMinutes}
                    onChange={(e) => setExamForm((p) => ({ ...p, durationMinutes: e.target.value }))} />
                </label>
                <label>Pass Percentage (%)
                  <input type="number" min={1} max={100} required value={examForm.passPercentage}
                    onChange={(e) => setExamForm((p) => ({ ...p, passPercentage: e.target.value }))} />
                </label>
                <label className="wide">Description / Instructions
                  <input maxLength={1000} placeholder="Optional instructions for students"
                    value={examForm.description} onChange={(e) => setExamForm((p) => ({ ...p, description: e.target.value }))} />
                </label>
                <label className="exam-check-label">
                  <input type="checkbox" checked={examForm.isPublished}
                    onChange={(e) => setExamForm((p) => ({ ...p, isPublished: e.target.checked }))} />
                  <span>Published (visible to students once questions are added)</span>
                </label>
              </div>
              <div className="exam-form-actions">
                <button type="submit" className="role-primary" disabled={busy}>
                  {busy ? 'Saving…' : examForm.examId ? 'Update Exam' : 'Create Exam'}
                </button>
                {examForm.examId && (
                  <button type="button" className="att-quick-btn" onClick={() => setExamForm(EMPTY_EXAM)}>Cancel Edit</button>
                )}
              </div>
            </form>
          )}

          {loading ? <p className="role-state">Loading exams…</p> : exams.length === 0 ? (
            <p className="role-state">No exams created yet. Add your first exam above.</p>
          ) : (
            <div className="table-responsive">
              <table className="table align-middle">
                <thead>
                  <tr>
                    <th>Exam</th>
                    <th>Course / Branch</th>
                    <th>Duration &amp; Pass</th>
                    <th>Questions / Marks</th>
                    <th>Attempts</th>
                    <th>Status</th>
                    <th>Actions</th>
                  </tr>
                </thead>
                <tbody>
                  {exams.map((ex) => (
                    <tr key={ex.examId}>
                      <td>
                        <b>{ex.title}</b>
                        {ex.description && <small>{ex.description}</small>}
                      </td>
                      <td>
                        {ex.courseCode ? `${ex.courseName} (${ex.courseCode})` : 'All Courses'}
                        <small>{ex.branchName || 'All Branches'}</small>
                      </td>
                      <td>{ex.durationMinutes} min<small>Pass: {ex.passPercentage}%</small></td>
                      <td><strong>{ex.questionCount} Qs</strong><small>{ex.totalMarks} Marks</small></td>
                      <td>{ex.attemptCount}<small>{ex.passedCount} passed</small></td>
                      <td>
                        <span className={`status ${ex.isPublished ? '' : 'pending'}`}>
                          {ex.isPublished ? 'Published' : 'Draft'}
                        </span>
                      </td>
                      <td className="role-actions">
                        <button type="button" className="role-primary"
                          onClick={() => { setSelectedExamId(String(ex.examId)); setTab('questions') }}>
                          MCQs ({ex.questionCount})
                        </button>
                        {canWrite && (
                          <>
                            <button type="button" className="att-quick-btn"
                              onClick={() => setExamForm({
                                examId: ex.examId,
                                title: ex.title,
                                description: ex.description || '',
                                courseId: ex.courseId ? String(ex.courseId) : '',
                                branchId: ex.branchId ? String(ex.branchId) : '',
                                durationMinutes: ex.durationMinutes,
                                passPercentage: ex.passPercentage,
                                isPublished: ex.isPublished,
                              })}>
                              Edit
                            </button>
                            <button type="button" className="att-quick-btn" disabled={busy} onClick={() => togglePublish(ex)}>
                              {ex.isPublished ? 'Unpublish' : 'Publish'}
                            </button>
                          </>
                        )}
                        {canDelete && (
                          <button type="button" className="cert-btn reject" disabled={busy} onClick={() => deleteExam(ex.examId)}>
                            Delete
                          </button>
                        )}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </div>
      )}

      {tab === 'questions' && (
        <div className="exam-admin-layout">
          <div className="att-filter-bar">
            <label className="att-search-field">
              <span>Select Exam</span>
              <select value={selectedExamId} onChange={(e) => { setSelectedExamId(e.target.value); setQuestionForm(EMPTY_QUESTION) }}>
                <option value="">-- Choose Exam --</option>
                {exams.map((ex) => (
                  <option key={ex.examId} value={ex.examId}>
                    {ex.title} ({ex.questionCount} Qs)
                  </option>
                ))}
              </select>
            </label>
          </div>

          {selectedExamId && canWrite && (
            <form className="exam-form-card" onSubmit={saveQuestion}>
              <h3>{questionForm.questionId ? 'Edit MCQ Question' : 'Add Multiple Choice Question'}</h3>
              <div className="exam-form-grid">
                <label className="wide">Question Text <b>*</b>
                  <textarea rows={2} required maxLength={1500} placeholder="Type the question here..."
                    value={questionForm.questionText}
                    onChange={(e) => setQuestionForm((p) => ({ ...p, questionText: e.target.value }))} />
                </label>
                <label>Option A <b>*</b>
                  <input required maxLength={500} placeholder="Option A"
                    value={questionForm.optionA} onChange={(e) => setQuestionForm((p) => ({ ...p, optionA: e.target.value }))} />
                </label>
                <label>Option B <b>*</b>
                  <input required maxLength={500} placeholder="Option B"
                    value={questionForm.optionB} onChange={(e) => setQuestionForm((p) => ({ ...p, optionB: e.target.value }))} />
                </label>
                <label>Option C <b>*</b>
                  <input required maxLength={500} placeholder="Option C"
                    value={questionForm.optionC} onChange={(e) => setQuestionForm((p) => ({ ...p, optionC: e.target.value }))} />
                </label>
                <label>Option D <b>*</b>
                  <input required maxLength={500} placeholder="Option D"
                    value={questionForm.optionD} onChange={(e) => setQuestionForm((p) => ({ ...p, optionD: e.target.value }))} />
                </label>
                <label>Correct Option <b>*</b>
                  <select value={questionForm.correctOption}
                    onChange={(e) => setQuestionForm((p) => ({ ...p, correctOption: e.target.value }))}>
                    <option value="A">Option A</option>
                    <option value="B">Option B</option>
                    <option value="C">Option C</option>
                    <option value="D">Option D</option>
                  </select>
                </label>
                <label>Marks
                  <input type="number" min={1} max={100} required value={questionForm.marks}
                    onChange={(e) => setQuestionForm((p) => ({ ...p, marks: e.target.value }))} />
                </label>
              </div>
              <div className="exam-form-actions">
                <button type="submit" className="role-primary" disabled={busy}>
                  {busy ? 'Saving…' : questionForm.questionId ? 'Update Question' : '+ Add Question'}
                </button>
                {questionForm.questionId && (
                  <button type="button" className="att-quick-btn" onClick={() => setQuestionForm(EMPTY_QUESTION)}>Cancel Edit</button>
                )}
              </div>
            </form>
          )}

          {!selectedExamId ? (
            <p className="role-state">Select or create an exam to manage its MCQ questions.</p>
          ) : questions.length === 0 ? (
            <p className="role-state">No questions in this exam yet. Add your first MCQ above.</p>
          ) : (
            <div className="mcq-list">
              {questions.map((q, idx) => (
                <article key={q.questionId} className="mcq-card">
                  <div className="mcq-card-head">
                    <strong>Q{idx + 1}. {q.questionText}</strong>
                    <span className="mcq-marks-pill">{q.marks} mark{q.marks > 1 ? 's' : ''}</span>
                  </div>
                  <div className="mcq-options-grid">
                    {(['A', 'B', 'C', 'D']).map((letter) => (
                      <div key={letter} className={`mcq-opt ${q.correctOption === letter ? 'correct' : ''}`}>
                        <b>{letter}.</b> {q[`option${letter}`]}
                        {q.correctOption === letter && <span className="mcq-correct-tag">✓ Correct</span>}
                      </div>
                    ))}
                  </div>
                  {(canWrite || canDelete) && (
                    <div className="mcq-card-actions">
                      {canWrite && (
                        <button type="button" className="att-quick-btn"
                          onClick={() => setQuestionForm({
                            questionId: q.questionId,
                            questionText: q.questionText,
                            optionA: q.optionA,
                            optionB: q.optionB,
                            optionC: q.optionC,
                            optionD: q.optionD,
                            correctOption: q.correctOption,
                            marks: q.marks,
                          })}>
                          Edit
                        </button>
                      )}
                      {canDelete && (
                        <button type="button" className="cert-btn reject" disabled={busy} onClick={() => deleteQuestion(q.questionId)}>
                          Remove
                        </button>
                      )}
                    </div>
                  )}
                </article>
              ))}
            </div>
          )}
        </div>
      )}

      {tab === 'statuses' && (
        <div className="exam-admin-layout">
          {canWrite && studentsForPwd.length > 0 && (
            <form className="exam-pwd-bar" onSubmit={handleSetStudentPassword}>
              <strong>Set / Reset Student Exam Login Password:</strong>
              <select value={pwdStudentId} onChange={(e) => setPwdStudentId(e.target.value)} required>
                <option value="">Select Registered Student</option>
                {studentsForPwd.map((s) => (
                  <option key={s.studentId} value={s.studentId}>
                    {s.fullName} ({s.admissionNumber}{s.registrationNumber ? ` / ${s.registrationNumber}` : ''})
                  </option>
                ))}
              </select>
              <input
                type="password"
                minLength={6}
                required
                placeholder="New password (min 6 chars)"
                value={pwdValue}
                onChange={(e) => setPwdValue(e.target.value)}
              />
              <button type="submit" className="role-primary" disabled={busy}>
                {busy ? 'Saving…' : 'Set Password'}
              </button>
            </form>
          )}

          <div className="att-filter-bar">
            <label>
              <span>Filter by Exam</span>
              <select value={statusExamFilter} onChange={(e) => setStatusExamFilter(e.target.value)}>
                <option value="">All Exams</option>
                {exams.map((ex) => <option key={ex.examId} value={ex.examId}>{ex.title}</option>)}
              </select>
            </label>
            <label className="att-search-field">
              <span>Search Student / Exam</span>
              <input type="search" placeholder="Student name, Admission No., Exam..."
                value={statusSearch} onChange={(e) => setStatusSearch(e.target.value)} />
            </label>
          </div>

          {statuses.length === 0 ? (
            <p className="role-state">No student exam attempts recorded yet.</p>
          ) : (
            <div className="table-responsive">
              <table className="table align-middle">
                <thead>
                  <tr>
                    <th>Student</th>
                    <th>Branch / Course</th>
                    <th>Exam</th>
                    <th>Status</th>
                    <th>Score</th>
                    <th>Percentage</th>
                    <th>Submitted</th>
                  </tr>
                </thead>
                <tbody>
                  {statuses.map((st) => (
                    <tr key={st.attemptId}>
                      <td>
                        <b>{st.studentName}</b>
                        <small>{st.admissionNumber}{st.registrationNumber ? ` • ${st.registrationNumber}` : ''}</small>
                      </td>
                      <td>
                        {st.branchName}
                        <small>{st.courseCode || '—'}</small>
                      </td>
                      <td><strong>{st.examTitle}</strong></td>
                      <td>
                        {st.status === 'Completed' ? (
                          <span className={`att-pct-badge ${st.passed ? 'good' : 'low'}`}>
                            {st.passed ? 'Passed' : 'Failed'}
                          </span>
                        ) : (
                          <span className="att-pct-badge warn">In Progress</span>
                        )}
                      </td>
                      <td>
                        <strong>{st.obtainedMarks} / {st.totalMarks}</strong>
                        <small>{st.correctAnswers} / {st.totalQuestions} correct</small>
                      </td>
                      <td><strong>{st.percentage}%</strong></td>
                      <td>{st.submittedAt ? new Date(st.submittedAt).toLocaleString('en-IN') : '—'}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </div>
      )}
    </section>
  )
}

export function StudentExamPortal({ token, user, getApiData, requestJson }) {
  const [tab, setTab] = useState('available')
  const [available, setAvailable] = useState([])
  const [attempts, setAttempts] = useState([])
  const [activeExam, setActiveExam] = useState(null)
  const [answers, setAnswers] = useState({})
  const [secondsLeft, setSecondsLeft] = useState(0)
  const [resultView, setResultView] = useState(null)
  const [loading, setLoading] = useState(false)
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState('')

  const loadStudentData = useCallback(async () => {
    setLoading(true)
    setError('')
    try {
      const [avail, myAtt] = await Promise.all([
        getApiData(token, '/api/v1/student-exams'),
        getApiData(token, '/api/v1/student-exams/my-attempts'),
      ])
      setAvailable(avail || [])
      setAttempts(myAtt || [])
    } catch (err) {
      setError(err.message || 'Could not load exams.')
    } finally {
      setLoading(false)
    }
  }, [token, getApiData])

  useEffect(() => {
    let active = true
    Promise.resolve().then(() => {
      if (active) loadStudentData()
    })
    return () => { active = false }
  }, [loadStudentData])

  const submitCurrentExam = useCallback(async (examState, currentAnswers) => {
    if (!examState) return
    setBusy(true)
    setError('')
    try {
      const payload = {
        answers: examState.questions.map((q) => ({
          questionId: q.questionId,
          selectedOption: currentAnswers[q.questionId] || null,
        })),
      }
      const res = await requestJson(token, `/api/v1/student-exams/attempts/${examState.attempt.attemptId}/submit`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      })
      setActiveExam(null)
      setResultView(res)
      await loadStudentData()
    } catch (err) {
      setError(err.message || 'Could not submit exam.')
    } finally {
      setBusy(false)
    }
  }, [token, requestJson, loadStudentData])

  useEffect(() => {
    if (!activeExam || secondsLeft <= 0) return
    const id = window.setInterval(() => {
      setSecondsLeft((prev) => {
        if (prev <= 1) {
          window.clearInterval(id)
          submitCurrentExam(activeExam, answers)
          return 0
        }
        return prev - 1
      })
    }, 1000)
    return () => window.clearInterval(id)
  }, [activeExam, secondsLeft, answers, submitCurrentExam])

  async function startExam(examId) {
    setBusy(true)
    setError('')
    setResultView(null)
    try {
      const data = await requestJson(token, `/api/v1/student-exams/${examId}/start`, { method: 'POST' })
      setActiveExam(data)
      setAnswers({})
      setSecondsLeft((data?.attempt?.durationMinutes || 30) * 60)
    } catch (err) {
      setError(err.message || 'Could not start exam.')
    } finally {
      setBusy(false)
    }
  }

  async function openResult(attemptId) {
    setBusy(true)
    setError('')
    try {
      const res = await getApiData(token, `/api/v1/student-exams/attempts/${attemptId}/result`)
      setResultView(res)
    } catch (err) {
      setError(err.message || 'Could not load score details.')
    } finally {
      setBusy(false)
    }
  }

  const formatTimer = (secs) => {
    const m = Math.floor(secs / 60)
    const s = secs % 60
    return `${String(m).padStart(2, '0')}:${String(s).padStart(2, '0')}`
  }

  if (activeExam) {
    const answeredCount = Object.values(answers).filter(Boolean).length
    const totalQ = activeExam.questions.length
    return (
      <section className="panel module-panel">
        <div className="student-exam-runner-head">
          <div>
            <small>Live MCQ Examination</small>
            <h2>{activeExam.attempt.title}</h2>
            <p className="student-exam-sub">
              Answered {answeredCount} of {totalQ} questions • Total Marks: {activeExam.attempt.totalMarks} • Pass: {activeExam.attempt.passPercentage}%
            </p>
          </div>
          <div className="student-timer-box">
            <span className={`student-timer ${secondsLeft < 60 ? 'urgent' : ''}`}>⏱ {formatTimer(secondsLeft)}</span>
            <button
              type="button"
              className="role-primary"
              disabled={busy}
              onClick={() => {
                if (window.confirm(`Submit exam now? You answered ${answeredCount} of ${totalQ} questions.`)) {
                  submitCurrentExam(activeExam, answers)
                }
              }}>
              {busy ? 'Submitting…' : 'Submit Exam'}
            </button>
          </div>
        </div>

        {error && <div className="login-error" role="alert">{error}</div>}

        <div className="mcq-list">
          {activeExam.questions.map((q, idx) => (
            <article key={q.questionId} className="mcq-card">
              <div className="mcq-card-head">
                <strong>Q{idx + 1}. {q.questionText}</strong>
                <span className="mcq-marks-pill">{q.marks} mark{q.marks > 1 ? 's' : ''}</span>
              </div>
              <div className="mcq-options-grid">
                {(['A', 'B', 'C', 'D']).map((letter) => {
                  const selected = answers[q.questionId] === letter
                  return (
                    <button
                      key={letter}
                      type="button"
                      className={`mcq-choice-btn ${selected ? 'selected' : ''}`}
                      onClick={() => setAnswers((prev) => ({ ...prev, [q.questionId]: letter }))}>
                      <b>{letter}.</b> <span>{q[`option${letter}`]}</span>
                    </button>
                  )
                })}
              </div>
            </article>
          ))}
        </div>
      </section>
    )
  }

  if (resultView?.summary) {
    const s = resultView.summary
    return (
      <section className="panel module-panel">
        <div className="enquiry-toolbar">
          <div>
            <small>Exam Scorecard</small>
            <h2>{s.examTitle}</h2>
          </div>
          <button type="button" className="role-primary" onClick={() => setResultView(null)}>
            ← Back to My Exams
          </button>
        </div>

        <div className={`score-hero-card ${s.passed ? 'passed' : 'failed'}`}>
          <div>
            <span className="score-status-pill">{s.passed ? '🎉 PASSED' : 'TRY AGAIN — FAILED'}</span>
            <h3>{s.obtainedMarks} / {s.totalMarks} Marks ({s.percentage}%)</h3>
            <p>
              Correct Answers: <strong>{s.correctAnswers} / {s.totalQuestions}</strong> • Pass Requirement: {s.passPercentage}%
            </p>
          </div>
        </div>

        <div className="mcq-list">
          {(resultView.breakdown || []).map((q, idx) => (
            <article key={q.questionId} className="mcq-card">
              <div className="mcq-card-head">
                <strong>Q{idx + 1}. {q.questionText}</strong>
                <span className={`att-pct-badge ${q.isCorrect ? 'good' : 'low'}`}>
                  {q.isCorrect ? `✓ +${q.marksAwarded}` : '✗ 0'} / {q.marks}
                </span>
              </div>
              <div className="mcq-options-grid">
                {(['A', 'B', 'C', 'D']).map((letter) => {
                  const isCorrect = q.correctOption === letter
                  const isPicked = q.selectedOption === letter
                  return (
                    <div
                      key={letter}
                      className={`mcq-opt ${isCorrect ? 'correct' : isPicked ? 'wrong' : ''}`}>
                      <b>{letter}.</b> {q[`option${letter}`]}
                      {isCorrect && <span className="mcq-correct-tag">✓ Correct</span>}
                      {isPicked && !isCorrect && <span className="mcq-wrong-tag">Your Answer</span>}
                    </div>
                  )
                })}
              </div>
            </article>
          ))}
        </div>
      </section>
    )
  }

  return (
    <section className="panel module-panel">
      <div className="enquiry-toolbar">
        <div className="enquiry-toolbar-left">
          <div>
            <small>
              {user?.admissionNumber || 'Student'}{user?.courseName ? ` • ${user.courseName}` : ''}{user?.branchName ? ` • ${user.branchName}` : ''}
            </small>
            <h2>Student Exam Portal</h2>
          </div>
          <div className="rbac-tabs cert-subtabs" role="tablist">
            <button type="button" role="tab" aria-selected={tab === 'available'} className={tab === 'available' ? 'active' : ''}
              onClick={() => setTab('available')}>
              Available Exams ({available.length})
            </button>
            <button type="button" role="tab" aria-selected={tab === 'scores'} className={tab === 'scores' ? 'active' : ''}
              onClick={() => setTab('scores')}>
              My Scores ({attempts.length})
            </button>
          </div>
        </div>
      </div>

      {error && <div className="login-error" role="alert">{error}</div>}

      {loading ? <p className="role-state">Loading exams…</p> : tab === 'available' ? (
        available.length === 0 ? (
          <p className="role-state">No published exams are assigned to your course yet.</p>
        ) : (
          <div className="student-exam-grid">
            {available.map((ex) => (
              <article key={ex.examId} className="student-exam-card">
                <div className="student-exam-card-top">
                  <span className="pub-course-code">{ex.courseCode || 'ALL COURSES'}</span>
                  <span className="mcq-marks-pill">{ex.durationMinutes} min</span>
                </div>
                <h3>{ex.title}</h3>
                {ex.description && <p>{ex.description}</p>}
                <div className="student-exam-meta">
                  <span>Questions: <b>{ex.questionCount}</b></span>
                  <span>Total Marks: <b>{ex.totalMarks}</b></span>
                  <span>Pass: <b>{ex.passPercentage}%</b></span>
                </div>
                {ex.latestStatus === 'Completed' && (
                  <div className="student-last-score">
                    Last Score: <strong>{ex.latestObtainedMarks}/{ex.latestTotalMarks} ({ex.latestPercentage}%)</strong>
                    <span className={`att-pct-badge ${ex.latestPassed ? 'good' : 'low'}`}>
                      {ex.latestPassed ? 'Passed' : 'Failed'}
                    </span>
                  </div>
                )}
                <div className="student-exam-card-actions">
                  <button type="button" className="role-primary" disabled={busy} onClick={() => startExam(ex.examId)}>
                    {ex.latestStatus === 'InProgress' ? 'Resume Exam →' : ex.latestStatus === 'Completed' ? 'Retake Exam →' : 'Start Exam →'}
                  </button>
                  {ex.latestAttemptId && ex.latestStatus === 'Completed' && (
                    <button type="button" className="att-quick-btn" disabled={busy} onClick={() => openResult(ex.latestAttemptId)}>
                      View Score
                    </button>
                  )}
                </div>
              </article>
            ))}
          </div>
        )
      ) : attempts.length === 0 ? (
        <p className="role-state">You haven&apos;t taken any exams yet.</p>
      ) : (
        <div className="table-responsive">
          <table className="table align-middle">
            <thead>
              <tr>
                <th>Exam</th>
                <th>Status</th>
                <th>Score</th>
                <th>Percentage</th>
                <th>Date</th>
                <th>Review</th>
              </tr>
            </thead>
            <tbody>
              {attempts.map((a) => (
                <tr key={a.attemptId}>
                  <td><strong>{a.examTitle}</strong></td>
                  <td>
                    {a.status === 'Completed' ? (
                      <span className={`att-pct-badge ${a.passed ? 'good' : 'low'}`}>{a.passed ? 'Passed' : 'Failed'}</span>
                    ) : (
                      <span className="att-pct-badge warn">In Progress</span>
                    )}
                  </td>
                  <td><strong>{a.obtainedMarks} / {a.totalMarks}</strong><small>{a.correctAnswers}/{a.totalQuestions} correct</small></td>
                  <td><strong>{a.percentage}%</strong></td>
                  <td>{a.submittedAt ? new Date(a.submittedAt).toLocaleString('en-IN') : '—'}</td>
                  <td>
                    {a.status === 'Completed' && (
                      <button type="button" className="role-primary" disabled={busy} onClick={() => openResult(a.attemptId)}>
                        View Score &amp; Answers
                      </button>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </section>
  )
}
