import { useCallback, useEffect, useRef, useState } from 'react'
import * as XLSX from 'xlsx'
import { jsPDF } from 'jspdf'
import autoTable from 'jspdf-autotable'
import 'bootstrap/dist/css/bootstrap.min.css'
import './App.css'
import PublicLanding from './PublicLanding.jsx'
import FunCursorLayer from './FunCursorLayer.jsx'
import { triggerBurstAt, useCursorCapable } from './funCursorUtils.js'
import { AppOwlBuddy, GyanuMascot, LoginFloatingCartoons } from './LandingCartoons.jsx'
import AttendancePage from './AttendancePage.jsx'
import { AdminExamsPage, StudentExamPortal } from './ExamsModule.jsx'

const isLocalHost = ['localhost', '127.0.0.1'].includes(window.location.hostname)
const API_URL = isLocalHost
  ? (import.meta.env.VITE_API_URL || `http://${window.location.hostname || 'localhost'}:5180`)
  : ''
const todayLabel = new Intl.DateTimeFormat(undefined, { dateStyle: 'full' }).format(new Date())
const dateInputToday = new Date().toISOString().slice(0, 10)

const menuItems = [
  { label: 'Dashboard', icon: '⌂', path: '/dashboard' },
  { label: 'Student Enquiry', icon: '✉', path: '/enquiries' },
  { label: 'View Enquiry', icon: '☰', path: '/enquiries/view' },
  { label: 'Student Registration', icon: '＋', path: '/registration' },
  { label: 'View Registration', icon: '▤', path: '/students' },
  { label: 'Attendance', icon: '✓', path: '/attendance' },
  { label: 'Exams', icon: '✎', path: '/exams' },
  { label: 'Student Exams', icon: '★', path: '/student-exams' },
  { label: 'Master Data', icon: '❖', path: '/masters' },
  { label: 'Role Management', icon: '⚿', path: '/admin/roles' },
]

function exportToExcel(rows, sheetName, fileName) {
  const worksheet = XLSX.utils.json_to_sheet(rows)
  const workbook = XLSX.utils.book_new()
  XLSX.utils.book_append_sheet(workbook, worksheet, sheetName)
  XLSX.writeFile(workbook, fileName)
}

function exportToPdf(title, subtitle, head, body, fileName) {
  const doc = new jsPDF({ orientation: 'landscape', unit: 'pt', format: 'a4' })
  doc.setFontSize(14)
  doc.text(title, 40, 34)
  doc.setFontSize(9)
  doc.setTextColor(90)
  doc.text(subtitle, 40, 50)
  autoTable(doc, {
    startY: 62,
    head: [head],
    body,
    styles: { fontSize: 8, cellPadding: 4, overflow: 'linebreak' },
    headStyles: { fillColor: [27, 16, 56], textColor: [255, 190, 11], fontStyle: 'bold' },
    alternateRowStyles: { fillColor: [255, 251, 235] },
    margin: { left: 32, right: 32 },
  })
  doc.save(fileName)
}

function PaginationBar({ page, pageSize, totalCount, totalPages, onPageChange, label = 'Pagination' }) {
  const safeTotalPages = Math.max(1, totalPages || 1)
  const startIndex = totalCount === 0 ? 0 : (page - 1) * pageSize + 1
  const endIndex = Math.min(totalCount, page * pageSize)
  const pageNumbers = Array.from({ length: safeTotalPages }, (_, index) => index + 1)
    .filter((num) => num === 1 || num === safeTotalPages || Math.abs(num - page) <= 2)

  return (
    <div className="pagination-bar" aria-label={label}>
      <span className="pagination-summary">
        Showing {startIndex}–{endIndex} of {totalCount} (Page {page} of {safeTotalPages})
      </span>
      <div className="pagination-controls">
        <button type="button" disabled={page <= 1} onClick={() => onPageChange(1)}>First</button>
        <button type="button" disabled={page <= 1} onClick={() => onPageChange(Math.max(1, page - 1))}>Prev</button>
        {pageNumbers.map((num, idx) => (
          <span key={num} className="pagination-num-wrap">
            {idx > 0 && pageNumbers[idx - 1] !== num - 1 && <span className="pagination-ellipsis">…</span>}
            <button type="button" className={num === page ? 'active' : ''} onClick={() => onPageChange(num)}>
              {num}
            </button>
          </span>
        ))}
        <button type="button" disabled={page >= safeTotalPages} onClick={() => onPageChange(Math.min(safeTotalPages, page + 1))}>Next</button>
        <button type="button" disabled={page >= safeTotalPages} onClick={() => onPageChange(safeTotalPages)}>Last</button>
      </div>
    </div>
  )
}
const pageHash = (label) => label.toLowerCase().replace(/\s+/g, '-')

let refreshPromise = null

async function refreshAccessSession() {
  if (!refreshPromise) {
    refreshPromise = fetch(`${API_URL}/api/v1/auth/refresh`, {
      method: 'POST',
      credentials: 'include',
    })
      .then(async (response) => {
        if (!response.ok) return null
        const result = await response.json()
        const signedInUser = {
          fullName: result.fullName,
          userId: result.userId,
          branchId: result.branchId ?? null,
          roles: result.roles || [],
          permissions: result.permissions || {},
        }
        sessionStorage.setItem('gyanodaya.accessToken', result.accessToken)
        sessionStorage.setItem('gyanodaya.user', JSON.stringify(signedInUser))
        window.dispatchEvent(new CustomEvent('gyanodaya:session-refreshed', {
          detail: { accessToken: result.accessToken, user: signedInUser },
        }))
        return result.accessToken
      })
      .catch(() => null)
      .finally(() => { refreshPromise = null })
  }
  return refreshPromise
}

async function apiFetch(token, path, options = {}) {
  const send = (bearer) => fetch(`${API_URL}${path}`, {
    ...options,
    credentials: 'include',
    headers: {
      ...(bearer ? { Authorization: `Bearer ${bearer}` } : {}),
      ...options.headers,
    },
  })

  const activeToken = sessionStorage.getItem('gyanodaya.accessToken') || token
  let response = await send(activeToken)
  if (response.status === 401) {
    const freshToken = await refreshAccessSession()
    if (freshToken) {
      response = await send(freshToken)
    } else {
      sessionStorage.removeItem('gyanodaya.accessToken')
      sessionStorage.removeItem('gyanodaya.user')
      window.dispatchEvent(new CustomEvent('gyanodaya:session-expired'))
    }
  }
  return response
}

async function requestJson(token, path, options = {}) {
  const response = await apiFetch(token, path, {
    ...options,
    headers: {
      ...(options.body && !(options.body instanceof FormData) ? { 'Content-Type': 'application/json' } : {}),
      ...options.headers,
    },
  })
  if (!response.ok) {
    const body = await response.json().catch(() => ({}))
    throw new Error(body.message || (response.status === 401 ? 'Your session expired. Please sign in again.' : `Request failed (${response.status}).`))
  }
  return response.status === 204 ? null : response.json()
}

async function getApiData(token, path) {
  const response = await apiFetch(token, path)
  if (!response.ok) {
    const body = await response.json().catch(() => ({}))
    throw new Error(body.message || (response.status === 401 ? 'Your session expired. Please sign in again.' : `Could not load data (${response.status}).`))
  }
  return response.json()
}

function useApiData(token, path) {
  const [data, setData] = useState(null)
  const [error, setError] = useState('')
  const [loading, setLoading] = useState(true)

  useEffect(() => {
    let active = true
    getApiData(token, path)
      .then((result) => { if (active) setData(result) })
      .catch((requestError) => { if (active) setError(requestError.message) })
      .finally(() => { if (active) setLoading(false) })
    return () => { active = false }
  }, [token, path])

  return { data, error, loading }
}

function Login({ onLogin, notice = '', onBack, funEnabled = true, onToggleFun, customCursorActive = false, onCelebrate }) {
  const [loginMode, setLoginMode] = useState('staff')
  const [userName, setUserName] = useState('')
  const [password, setPassword] = useState('')
  const [error, setError] = useState('')
  const [busy, setBusy] = useState(false)

  async function submit(event) {
    event.preventDefault()
    setError('')
    setBusy(true)
    try {
      const endpoint = loginMode === 'student' ? '/api/v1/auth/student-login' : '/api/v1/auth/login'
      const payload = loginMode === 'student'
        ? { identifier: userName, password }
        : { userName, password }
      const response = await fetch(`${API_URL}${endpoint}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        credentials: 'include',
        body: JSON.stringify(payload),
      })
      const result = await response.json()
      if (!response.ok) {
        throw new Error(result.message || 'Unable to sign in. Check your credentials.')
      }
      if (funEnabled && onCelebrate) {
        onCelebrate(window.innerWidth / 2, window.innerHeight * 0.4, 18)
      }
      onLogin(result)
    } catch (requestError) {
      setError(requestError.message || 'Cannot reach the sign-in service.')
    } finally {
      setBusy(false)
    }
  }

  return (
    <div className={`login-screen ${customCursorActive ? 'pub-custom-cursor-active' : ''}`}>
      {funEnabled && <LoginFloatingCartoons />}
      {onToggleFun && (
        <button
          type="button"
          className="login-fx-toggle"
          onClick={onToggleFun}
          title="Toggle animated cartoons & custom sparkle cursor">
          {funEnabled ? '✨ Fun Mode: ON' : '✨ Fun Mode: OFF'}
        </button>
      )}
      <form className="login-card" onSubmit={submit}>
        <div className="login-top-row">
          <div className="brand login-brand">
            <img src="/gyanodaya-logo.png" alt="Gyanodaya Academy" className="brand-logo" />
            <div><strong>Gyanodaya</strong><small>Academy</small></div>
          </div>
          {funEnabled && (
            <div className="login-mini-mascot">
              <GyanuMascot onCelebrate={onCelebrate} />
            </div>
          )}
        </div>
        <div className="login-mode-tabs" role="tablist" aria-label="Login type">
          <button
            type="button"
            role="tab"
            aria-selected={loginMode === 'staff'}
            className={loginMode === 'staff' ? 'active' : ''}
            onClick={() => { setLoginMode('staff'); setError('') }}>
            Staff / Admin
          </button>
          <button
            type="button"
            role="tab"
            aria-selected={loginMode === 'student'}
            className={loginMode === 'student' ? 'active' : ''}
            onClick={() => { setLoginMode('student'); setError('') }}>
            Student Exam Login
          </button>
        </div>
        <p className="eyebrow">{loginMode === 'student' ? 'STUDENT EXAM PORTAL' : 'INSTITUTE MANAGEMENT'}</p>
        <h1>{loginMode === 'student' ? 'Student Login' : 'Welcome back'}</h1>
        <p className="login-description">
          {loginMode === 'student'
            ? 'Sign in with your Admission No., Redg No., Email, or Mobile to take exams and view scores.'
            : 'Sign in to continue to your academy workspace.'}
        </p>
        {(error || notice) && <div className="login-error" role="alert">{error || notice}</div>}
        <label htmlFor="username">{loginMode === 'student' ? 'Admission No. / Redg No. / Email / Mobile' : 'Username'}</label>
        <input id="username" autoComplete="username" required value={userName}
          placeholder={loginMode === 'student' ? 'e.g. GA-2026-100001 or mobile' : 'Enter username'}
          onChange={(event) => setUserName(event.target.value)} />
        <label htmlFor="password">Password</label>
        <input id="password" type="password" autoComplete="current-password" required value={password}
          onChange={(event) => setPassword(event.target.value)} />
        <button className="sign-in-button" type="submit" disabled={busy}>
          {busy ? 'Signing in…' : loginMode === 'student' ? 'Sign in to Exam Portal' : 'Sign in'}
        </button>
        {onBack && (
          <button type="button" className="login-back-home" onClick={onBack}>
            ← Back to Main Website
          </button>
        )}
      </form>
    </div>
  )
}

const coursePalette = ['#3a86ff', '#ff006e', '#06d6a0', '#ffbe0b', '#8338ec', '#fb5607', '#0ea5e9', '#14b8a6']

function Dashboard({ token }) {
  const [selectedYear, setSelectedYear] = useState(() => new Date().getFullYear())
  const { data: analytics, error, loading } = useApiData(token, `/api/v1/dashboard/analytics?year=${selectedYear}`)
  const { data: admissions, error: admissionsError, loading: admissionsLoading } =
    useApiData(token, '/api/v1/admissions?take=5')

  const formatMoney = new Intl.NumberFormat('en-IN', {
    style: 'currency', currency: 'INR', maximumFractionDigits: 0,
  })

  const summary = analytics?.summary
  const monthlyTotals = analytics?.monthlyTotals || []
  const yearlyTotals = analytics?.yearlyTotals || []
  const monthlyCourseRegs = analytics?.monthlyCourseRegistrations || []
  const topCourses = analytics?.topCourses || []
  const availableYears = analytics?.availableYears || [selectedYear]

  // Build consistent color map per course appearing in monthly chart or top courses
  const legendCourses = []
  const seenCourseIds = new Set()
  for (const row of [...monthlyCourseRegs, ...topCourses]) {
    if (!seenCourseIds.has(row.courseId)) {
      seenCourseIds.add(row.courseId)
      legendCourses.push({
        courseId: row.courseId,
        courseCode: row.courseCode,
        courseName: row.courseName,
        color: coursePalette[legendCourses.length % coursePalette.length],
        yearCount: monthlyCourseRegs
          .filter((m) => m.courseId === row.courseId)
          .reduce((acc, m) => acc + m.registrationCount, 0),
      })
    }
  }
  const colorByCourseId = Object.fromEntries(legendCourses.map((c) => [c.courseId, c.color]))

  const maxMonthReg = Math.max(1, ...monthlyTotals.map((m) => m.registrationCount))
  const maxTopCourseReg = Math.max(1, ...topCourses.map((c) => c.registrationCount))
  const topCourse = topCourses[0] || null

  return (
    <>
      {error && <div className="login-error" role="alert">{error}</div>}

      <div className="dashboard-toolbar">
        <div className="dashboard-top-badge">
          <span className="dash-pill">MOST SALE COURSE</span>
          {loading ? (
            <strong>Loading…</strong>
          ) : topCourse && topCourse.registrationCount > 0 ? (
            <strong>
              {topCourse.courseName} ({topCourse.courseCode}) — {topCourse.registrationCount} sold • {formatMoney.format(topCourse.totalCourseFee)}
            </strong>
          ) : (
            <strong>No course sales recorded yet</strong>
          )}
        </div>
        <label className="dashboard-year-picker">
          <span>Year</span>
          <select value={selectedYear} onChange={(e) => setSelectedYear(Number(e.target.value))}>
            {availableYears.map((yr) => <option key={yr} value={yr}>{yr}</option>)}
          </select>
        </label>
      </div>

      <section className="metrics dashboard-kpis">
        <article>
          <span className="metric-icon blue">E</span>
          <div>
            <small>Student Enquiries</small>
            <strong>{loading ? '…' : summary?.totalEnquiries ?? 0}</strong>
            <span className="metric-sub">{summary?.openEnquiries ?? 0} open / follow-up</span>
          </div>
        </article>
        <article>
          <span className="metric-icon green">R</span>
          <div>
            <small>Registrations</small>
            <strong>{loading ? '…' : summary?.totalRegistrations ?? 0}</strong>
            <span className="metric-sub">{summary?.monthlyRegistrations ?? 0} this month</span>
          </div>
        </article>
        <article>
          <span className="metric-icon orange">M</span>
          <div>
            <small>This Month Course Fee</small>
            <strong>{loading ? '…' : formatMoney.format(summary?.currentMonthCourseFee ?? 0)}</strong>
            <span className="metric-sub">Current month total</span>
          </div>
        </article>
        <article>
          <span className="metric-icon purple">₹</span>
          <div>
            <small>Course Fee ({selectedYear})</small>
            <strong>{loading ? '…' : formatMoney.format(summary?.selectedYearCourseFee ?? 0)}</strong>
            <span className="metric-sub">{summary?.yearlyRegistrations ?? 0} reg. in {selectedYear}</span>
          </div>
        </article>
        <article className="kpi-total-fee">
          <span className="metric-icon blue">∑</span>
          <div>
            <small>All-Time Course Fee</small>
            <strong>{loading ? '…' : formatMoney.format(summary?.totalCourseFee ?? 0)}</strong>
            <span className="metric-sub">{summary?.activeCourses ?? 0} active courses</span>
          </div>
        </article>
      </section>

      <div className="dashboard-analytics-grid">
        <article className="panel chart-panel">
          <div className="panel-header">
            <div>
              <small>Course-wise breakdown ({selectedYear})</small>
              <h2>Monthly Registration — Course-wise</h2>
            </div>
            <span className="period-label">{summary?.yearlyRegistrations ?? 0} registrations</span>
          </div>

          <div className="stacked-chart-wrap" aria-label="Monthly registration course-wise chart">
            <div className="stacked-chart">
              {monthlyTotals.map((month) => {
                const courseSlices = monthlyCourseRegs.filter((r) => r.monthNumber === month.monthNumber)
                const totalHeightPct = month.registrationCount > 0
                  ? Math.max(12, Math.round((month.registrationCount / maxMonthReg) * 100))
                  : 0
                return (
                  <div className="stacked-bar-col" key={month.monthNumber}>
                    <div className="stacked-bar-track">
                      {month.registrationCount > 0 && (
                        <span className="stacked-bar-total">{month.registrationCount}</span>
                      )}
                      {month.registrationCount > 0 && (
                        <div className="stacked-bar-stack" style={{ height: `${totalHeightPct}%` }}>
                          {courseSlices.map((slice) => (
                            <div
                              key={slice.courseId}
                              className="stacked-bar-segment"
                              style={{
                                flexGrow: slice.registrationCount,
                                background: colorByCourseId[slice.courseId] || '#3a86ff',
                              }}
                              title={`${month.monthName} • ${slice.courseName} (${slice.courseCode}): ${slice.registrationCount} reg. (${formatMoney.format(slice.courseFeeTotal)})`}
                            />
                          ))}
                        </div>
                      )}
                    </div>
                    <span className="stacked-bar-label">{month.monthName}</span>
                  </div>
                )
              })}
            </div>
          </div>

          {legendCourses.length > 0 && (
            <div className="chart-legend">
              {legendCourses.map((course) => (
                <span className="legend-item" key={course.courseId}>
                  <i style={{ background: course.color }} />
                  <b>{course.courseCode}</b> {course.courseName} ({course.yearCount})
                </span>
              ))}
            </div>
          )}
        </article>

        <article className="panel top-courses-panel">
          <div className="panel-header">
            <div>
              <small>Sales ranking</small>
              <h2>Most Sale Course</h2>
            </div>
            <span className="period-label">{topCourses.length} courses</span>
          </div>

          {loading ? <p className="role-state">Loading courses…</p> : topCourses.length === 0 ? (
            <p className="role-state">No courses available.</p>
          ) : (
            <div className="top-courses-list">
              {topCourses.map((course, idx) => {
                const widthPct = course.registrationCount > 0
                  ? Math.max(10, Math.round((course.registrationCount / maxTopCourseReg) * 100))
                  : 0
                const barColor = colorByCourseId[course.courseId] || coursePalette[idx % coursePalette.length]
                return (
                  <div className={`top-course-row ${idx === 0 && course.registrationCount > 0 ? 'leader' : ''}`} key={course.courseId}>
                    <div className="top-course-head">
                      <div>
                        <span className="rank-badge">#{idx + 1}</span>
                        <strong>{course.courseName}</strong>
                        <small>{course.courseCode}</small>
                      </div>
                      <div className="top-course-figures">
                        <b>{course.registrationCount} reg.</b>
                        <span>{formatMoney.format(course.totalCourseFee)}</span>
                      </div>
                    </div>
                    <div className="top-course-bar-track">
                      <div className="top-course-bar-fill" style={{ width: `${widthPct}%`, background: barColor }} />
                    </div>
                  </div>
                )
              })}
            </div>
          )}
        </article>
      </div>

      <div className="dashboard-analytics-grid">
        <article className="panel">
          <div className="panel-header">
            <div>
              <small>Monthly breakdown</small>
              <h2>Month-wise Course Fee ({selectedYear})</h2>
            </div>
          </div>
          <div className="table-responsive">
            <table className="table align-middle compact-table">
              <thead>
                <tr><th>Month</th><th>Enquiries</th><th>Registrations</th><th>Course Fee</th></tr>
              </thead>
              <tbody>
                {monthlyTotals.map((m) => (
                  <tr key={m.monthNumber}>
                    <td><strong>{m.monthName} {selectedYear}</strong></td>
                    <td>{m.enquiryCount}</td>
                    <td>{m.registrationCount}</td>
                    <td><strong>{formatMoney.format(m.totalCourseFee)}</strong></td>
                  </tr>
                ))}
              </tbody>
              <tfoot>
                <tr>
                  <th>Total ({selectedYear})</th>
                  <th>{monthlyTotals.reduce((acc, m) => acc + m.enquiryCount, 0)}</th>
                  <th>{monthlyTotals.reduce((acc, m) => acc + m.registrationCount, 0)}</th>
                  <th>{formatMoney.format(summary?.selectedYearCourseFee ?? 0)}</th>
                </tr>
              </tfoot>
            </table>
          </div>
        </article>

        <article className="panel">
          <div className="panel-header">
            <div>
              <small>Annual breakdown</small>
              <h2>Year-wise Total Course Fee</h2>
            </div>
          </div>
          <div className="table-responsive">
            <table className="table align-middle compact-table">
              <thead>
                <tr><th>Year</th><th>Enquiries</th><th>Registrations</th><th>Total Course Fee</th></tr>
              </thead>
              <tbody>
                {yearlyTotals.map((y) => (
                  <tr key={y.yearNumber} className={y.yearNumber === selectedYear ? 'rbac-selected-row' : ''}>
                    <td><strong>{y.yearNumber}</strong></td>
                    <td>{y.enquiryCount}</td>
                    <td>{y.registrationCount}</td>
                    <td><strong>{formatMoney.format(y.totalCourseFee)}</strong></td>
                  </tr>
                ))}
              </tbody>
              <tfoot>
                <tr>
                  <th>All-Time Total</th>
                  <th>{yearlyTotals.reduce((acc, y) => acc + y.enquiryCount, 0)}</th>
                  <th>{yearlyTotals.reduce((acc, y) => acc + y.registrationCount, 0)}</th>
                  <th>{formatMoney.format(summary?.totalCourseFee ?? 0)}</th>
                </tr>
              </tfoot>
            </table>
          </div>
        </article>
      </div>

      <div className="content-grid">
        <AdmissionsTable rows={admissions || []} loading={admissionsLoading} error={admissionsError} />
      </div>
    </>
  )
}

function AdmissionsTable({ rows, loading, error }) {
  return (
    <article className="panel wide">
      <div className="panel-header"><div><small>Live database records</small><h2>Recent admissions</h2></div></div>
      {error && <div className="login-error" role="alert">{error}</div>}
      {loading ? <p className="role-state">Loading admissions…</p> : rows.length === 0 ?
        <p className="role-state">No admission records found.</p> :
      <div className="table-responsive">
        <table className="table align-middle">
          <thead><tr><th>Redg No.</th><th>Student</th><th>Course</th><th>Branch</th><th>Status</th></tr></thead>
          <tbody>{rows.map((admission) => <tr key={admission.admissionId}>
            <td><strong>{admission.registrationNumber || '—'}</strong></td>
            <td><b>{admission.applicantName}</b><small>{admission.phone || admission.email || '—'}</small></td>
            <td>{admission.courseName || '—'}</td><td>{admission.branchName}</td>
            <td><span className={`status ${admission.status === 'Enquiry' || admission.status === 'Pending' ? 'pending' : ''}`}>{admission.status}</span></td>
          </tr>)}</tbody>
        </table>
      </div>}
    </article>
  )
}

function ViewRegistrationPage({ token, user }) {
  const [activeTab, setActiveTab] = useState('students')
  const [search, setSearch] = useState('')
  const [page, setPage] = useState(1)
  const [pageSize, setPageSize] = useState(10)
  const [result, setResult] = useState({ items: [], totalCount: 0, page: 1, pageSize: 10, totalPages: 1 })
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [success, setSuccess] = useState('')

  const [certRequests, setCertRequests] = useState([])
  const [certStatusFilter, setCertStatusFilter] = useState('')
  const [certSearch, setCertSearch] = useState('')
  const [certLoading, setCertLoading] = useState(false)
  const [certBusyId, setCertBusyId] = useState(null)
  const [refreshTick, setRefreshTick] = useState(0)

  const [issueTarget, setIssueTarget] = useState(null)
  const [performanceNote, setPerformanceNote] = useState('')
  const [uploadCertFile, setUploadCertFile] = useState(null)
  const [uploadCertKey, setUploadCertKey] = useState(0)
  const [issuingCert, setIssuingCert] = useState(false)

  const [printingForm, setPrintingForm] = useState(null)
  const [idCardStudent, setIdCardStudent] = useState(null)
  const [loadingDetail, setLoadingDetail] = useState(false)
  const [exporting, setExporting] = useState('')

  const isAdminOrSuper = user?.roles?.some((r) => r === 'Super Admin' || r === 'Admin') ?? false
  const isFranchiseOwner = user?.roles?.includes('Franchise Owner') ?? false
  const canUseCertificates = isAdminOrSuper || isFranchiseOwner

  useEffect(() => {
    let active = true
    const params = new URLSearchParams({
      page: String(page),
      pageSize: String(pageSize),
    })
    if (search.trim()) params.set('search', search.trim())

    getApiData(token, `/api/v1/students?${params.toString()}`)
      .then((data) => { if (active) setResult(data) })
      .catch((requestError) => { if (active) setError(requestError.message) })
      .finally(() => { if (active) setLoading(false) })
    return () => { active = false }
  }, [token, search, page, pageSize, refreshTick])

  useEffect(() => {
    if (!canUseCertificates) return
    let active = true
    const params = new URLSearchParams()
    if (certStatusFilter) params.set('status', certStatusFilter)
    if (certSearch.trim()) params.set('search', certSearch.trim())
    const qs = params.toString() ? `?${params.toString()}` : ''
    getApiData(token, `/api/v1/certificates/requests${qs}`)
      .then((rows) => { if (active) setCertRequests(rows) })
      .catch((requestError) => { if (active) setError(requestError.message) })
      .finally(() => { if (active) setCertLoading(false) })
    return () => { active = false }
  }, [token, canUseCertificates, certStatusFilter, certSearch, refreshTick])

  async function postCertJson(path, body = null) {
    return requestJson(token, path, {
      method: 'POST',
      body: body ? JSON.stringify(body) : undefined,
    })
  }

  async function handleRequestCertificate(student) {
    setCertBusyId(student.studentId)
    setError('')
    setSuccess('')
    try {
      await postCertJson('/api/v1/certificates/request', { studentId: student.studentId })
      setSuccess(`Certificate request submitted for "${student.fullName}" (awaiting Admin approval).`)
      setRefreshTick((t) => t + 1)
    } catch (requestError) {
      setError(requestError.message)
    } finally {
      setCertBusyId(null)
    }
  }

  async function handleReviewCertificate(requestId, approve, label) {
    setCertBusyId(requestId)
    setError('')
    setSuccess('')
    try {
      await postCertJson(`/api/v1/certificates/${requestId}/${approve ? 'approve' : 'reject'}`, {})
      setSuccess(`Certificate request for "${label}" ${approve ? 'approved. You can now upload or generate the certificate.' : 'rejected.'}`)
      setRefreshTick((t) => t + 1)
    } catch (requestError) {
      setError(requestError.message)
    } finally {
      setCertBusyId(null)
    }
  }

  function openIssueModal(item) {
    setError('')
    setSuccess('')
    setPerformanceNote('')
    setUploadCertFile(null)
    setUploadCertKey((k) => k + 1)
    setIssueTarget(item)
  }

  async function handleGenerateCertificate() {
    if (!issueTarget) return
    setIssuingCert(true)
    setError('')
    setSuccess('')
    try {
      const issued = await postCertJson(`/api/v1/certificates/${issueTarget.certificateRequestId}/generate`, {
        performanceNote: performanceNote.trim() || null,
      })
      setSuccess(`Generated certificate ${issued.certificateNumber} (Key: ${issued.verificationKey}) for "${issueTarget.studentName}". Ready to download.`)
      setIssueTarget(null)
      setRefreshTick((t) => t + 1)
    } catch (requestError) {
      setError(requestError.message)
    } finally {
      setIssuingCert(false)
    }
  }

  async function handleUploadCertificate(event) {
    event.preventDefault()
    if (!issueTarget) return
    if (!uploadCertFile) {
      setError('Select a certificate file (PDF, PNG, or JPEG) to upload.')
      return
    }
    setIssuingCert(true)
    setError('')
    setSuccess('')
    try {
      const formData = new FormData()
      formData.append('certificateFile', uploadCertFile)
      const issued = await requestJson(token, `/api/v1/certificates/${issueTarget.certificateRequestId}/upload`, {
        method: 'POST',
        body: formData,
      })
      setSuccess(`Uploaded certificate ${issued.certificateNumber} (Key: ${issued.verificationKey}, ${issued.certificateFileName}) for "${issueTarget.studentName}".`)
      setIssueTarget(null)
      setRefreshTick((t) => t + 1)
    } catch (requestError) {
      setError(requestError.message)
    } finally {
      setIssuingCert(false)
    }
  }

  async function handleDownloadCertificate(requestId, fallbackName) {
    setError('')
    try {
      const response = await apiFetch(token, `/api/v1/certificates/${requestId}/download`)
      if (!response.ok) {
        const payload = await response.json().catch(() => ({}))
        throw new Error(payload.message || `Download failed (${response.status}).`)
      }
      const disposition = response.headers.get('content-disposition') || ''
      const match = /filename="?([^"]+)"?/i.exec(disposition)
      const fileName = match?.[1] || fallbackName || `certificate-${requestId}.pdf`
      const blob = await response.blob()
      const url = URL.createObjectURL(blob)
      const anchor = document.createElement('a')
      anchor.href = url
      anchor.download = fileName
      document.body.appendChild(anchor)
      anchor.click()
      anchor.remove()
      window.setTimeout(() => URL.revokeObjectURL(url), 1000)
    } catch (requestError) {
      setError(requestError.message)
    }
  }

  async function openStudentDocument(studentId, mode) {
    setLoadingDetail(true)
    setError('')
    try {
      const detail = await getApiData(token, `/api/v1/students/${studentId}/admission-form`)
      if (mode === 'form') {
        setIdCardStudent(null)
        setPrintingForm(detail)
      } else {
        setPrintingForm(null)
        setIdCardStudent(detail)
      }
    } catch (requestError) {
      setError(requestError.message)
    } finally {
      setLoadingDetail(false)
    }
  }

  const formatDate = (value) => value ? new Date(value).toLocaleDateString('en-IN') : '—'
  const formatMoney = (value) => value != null
    ? new Intl.NumberFormat('en-IN', { style: 'currency', currency: 'INR', maximumFractionDigits: 2 }).format(value)
    : '—'

  async function handleExport(format) {
    setExporting(format)
    setError('')
    try {
      const query = search.trim() ? `?search=${encodeURIComponent(search.trim())}` : ''
      const allRows = await getApiData(token, `/api/v1/students/export${query}`)
      if (allRows.length === 0) {
        setError('No student registrations available to export.')
        return
      }
      if (format === 'excel') {
        const sheetRows = allRows.map((s) => ({
          'Redg No.': s.registrationNumber || '',
          'Admission No.': s.admissionNumber,
          'Student Name': [s.title, s.fullName].filter(Boolean).join(' '),
          'Father Name': s.fatherName || '',
          'Mother Name': s.motherName || '',
          Gender: s.gender || '',
          DOB: formatDate(s.dateOfBirth),
          Course: s.courseName ? `${s.courseName} (${s.courseCode})` : '',
          'Duration (Months)': s.durationMonths ?? '',
          Batch: s.batchName || '',
          'Course Fee': s.courseFee ?? '',
          'Admission Amount': s.admissionAmount ?? 0,
          'Monthly Amount': s.monthlyAmount ?? 0,
          'Admission Date': formatDate(s.admissionDate || s.createdAt),
          Mobile: s.phone || '',
          'Guardian Mobile': s.guardianPhone || '',
          Email: s.email || '',
          Category: s.category || '',
          'Learning Mode': s.learningMode || '',
          'Registered Under': s.registeredUnder || '',
          'Sheet No.': s.sheetNo || '',
          Address: s.address || '',
          District: s.district || '',
          State: s.state || '',
          Country: s.country || 'India',
          'Pin Code': s.pinCode || '',
          Branch: s.branchName,
          Status: s.isActive ? 'Active' : 'Inactive',
        }))
        exportToExcel(sheetRows, 'Registrations', 'student-registrations.xlsx')
      } else {
        exportToPdf(
          'Gyanodaya Academy — Student Registrations',
          `Total records: ${allRows.length} • Generated on ${new Date().toLocaleDateString('en-IN')}`,
          ['Redg No.', 'Admission No.', 'Student', 'Course', 'Fee', 'Adm. Amt', 'Monthly Amt', 'Adm. Date', 'Mobile', 'Branch', 'Status'],
          allRows.map((s) => [
            s.registrationNumber || '—',
            s.admissionNumber,
            [s.title, s.fullName].filter(Boolean).join(' '),
            s.fatherName || '—',
            s.courseName ? `${s.courseName} (${s.courseCode})` : '—',
            s.courseFee != null ? `Rs. ${s.courseFee}` : '—',
            s.admissionAmount != null ? `Rs. ${s.admissionAmount}` : 'Rs. 0',
            s.monthlyAmount != null ? `Rs. ${s.monthlyAmount}` : 'Rs. 0',
            formatDate(s.admissionDate || s.createdAt),
            s.phone || '—',
            s.branchName,
            s.isActive ? 'Active' : 'Inactive',
          ]),
          'student-registrations.pdf',
        )
      }
    } catch (requestError) {
      setError(requestError.message)
    } finally {
      setExporting('')
    }
  }

  const pendingCertCount = certRequests.filter((r) => r.status === 'Pending').length

  return (
    <section className="panel module-panel view-registration-panel">
      <div className="enquiry-toolbar no-print">
        <div className="enquiry-toolbar-left">
          <div>
            <small>Live database records</small>
            <h2>View Registration</h2>
          </div>
          {canUseCertificates && (
            <div className="rbac-tabs cert-subtabs" role="tablist" aria-label="Registration and certificate sections">
              <button type="button" role="tab" aria-selected={activeTab === 'students'}
                className={activeTab === 'students' ? 'active' : ''}
                onClick={() => { setActiveTab('students'); setError(''); setSuccess('') }}>
                Registered Students
              </button>
              <button type="button" role="tab" aria-selected={activeTab === 'certificates'}
                className={activeTab === 'certificates' ? 'active' : ''}
                onClick={() => { setActiveTab('certificates'); setError(''); setSuccess('') }}>
                Certificate Requests{pendingCertCount > 0 ? ` (${pendingCertCount})` : ''}
              </button>
            </div>
          )}
        </div>
        {activeTab === 'students' ? (
          <div className="enquiry-toolbar-right">
            <input
              type="search"
              className="enquiry-search"
              aria-label="Search student registrations"
              placeholder="Search Redg No., Name, Phone..."
              value={search}
              onChange={(event) => { setSearch(event.target.value); setPage(1) }}
            />
            <select
              className="page-size-select"
              aria-label="Rows per page"
              value={pageSize}
              onChange={(event) => { setPageSize(Number(event.target.value)); setPage(1) }}>
              <option value={10}>10 / page</option>
              <option value={25}>25 / page</option>
              <option value={50}>50 / page</option>
            </select>
            <div className="export-actions">
              <button type="button" className="export-btn excel" disabled={Boolean(exporting)} onClick={() => handleExport('excel')}>
                {exporting === 'excel' ? 'Exporting…' : 'Export Excel'}
              </button>
              <button type="button" className="export-btn pdf" disabled={Boolean(exporting)} onClick={() => handleExport('pdf')}>
                {exporting === 'pdf' ? 'Exporting…' : 'Export PDF'}
              </button>
            </div>
            <span className="role-count">{result.totalCount} registrations</span>
          </div>
        ) : (
          <div className="enquiry-toolbar-right">
            <input
              type="search"
              className="enquiry-search"
              aria-label="Search certificate requests"
              placeholder="Search student, branch, cert no..."
              value={certSearch}
              onChange={(event) => setCertSearch(event.target.value)}
            />
            <select
              className="page-size-select"
              aria-label="Filter certificate status"
              value={certStatusFilter}
              onChange={(event) => setCertStatusFilter(event.target.value)}>
              <option value="">All Statuses</option>
              <option value="Pending">Pending Approval</option>
              <option value="Approved">Approved</option>
              <option value="Issued">Issued</option>
              <option value="Rejected">Rejected</option>
            </select>
            <span className="role-count">{certRequests.length} requests</span>
          </div>
        )}
      </div>

      {error && <div className="login-error no-print" role="alert">{error}</div>}
      {success && <div className="registration-success no-print" role="status">{success}</div>}

      {activeTab === 'students' && (
        <div className="no-print">
          {loading ? <p className="role-state">Loading registrations…</p> : result.items.length === 0 ? (
            <p className="role-state">No student registrations found.</p>
          ) : (
            <>
              <div className="table-responsive">
                <table className="table align-middle">
                  <thead>
                    <tr>
                      <th>Redg No.</th>
                      <th>Admission No.</th>
                      <th>Student</th>
                      <th>Course</th>
                      <th>Course Fee</th>
                      <th>Admission Amt</th>
                      <th>Monthly Amt</th>
                      <th>Admission Date</th>
                      <th>Branch</th>
                      <th>Status</th>
                      {canUseCertificates && <th>Certificate</th>}
                      <th>Actions</th>
                    </tr>
                  </thead>
                  <tbody>
                    {result.items.map((student) => {
                      const certStatus = student.certificateStatus
                      const admAmt = Number(student.admissionAmount ?? 0)
                      const feeAmt = Number(student.courseFee ?? 0)
                      const durationMonths = Number(student.durationMonths ?? 0)
                      const monthlyAmt = student.monthlyAmount != null
                        ? Number(student.monthlyAmount)
                        : (durationMonths > 0 && feeAmt >= admAmt ? (feeAmt - admAmt) / durationMonths : 0)
                      return (
                        <tr key={student.studentId}>
                          <td><strong>{student.registrationNumber || '—'}</strong></td>
                          <td>{student.admissionNumber}</td>
                          <td>
                            <b>{student.fullName}</b>
                            <small>{student.phone || student.email || '—'}</small>
                          </td>
                          <td>
                            {student.courseName ? `${student.courseName} (${student.courseCode})` : '—'}
                            {durationMonths > 0 && <small>{durationMonths} Months</small>}
                          </td>
                          <td><strong>{formatMoney(student.courseFee)}</strong></td>
                          <td>{formatMoney(admAmt)}</td>
                          <td><strong>{formatMoney(monthlyAmt)}</strong></td>
                          <td>{formatDate(student.admissionDate || student.createdAt)}</td>
                          <td>{student.branchName}</td>
                          <td><span className={`status ${student.isActive ? '' : 'pending'}`}>{student.isActive ? 'Active' : 'Inactive'}</span></td>
                          {canUseCertificates && (
                            <td>
                              {certStatus === 'Issued' ? (
                                <>
                                  <span className="cert-pill issued">{student.certificateNumber || 'Issued'}</span>
                                  {student.verificationKey && <small className="cert-key-label">Key: {student.verificationKey}</small>}
                                </>
                              ) : certStatus === 'Approved' ? (
                                <span className="cert-pill approved">Approved</span>
                              ) : certStatus === 'Pending' ? (
                                <span className="cert-pill pending">Pending Approval</span>
                              ) : certStatus === 'Rejected' ? (
                                <span className="cert-pill rejected">Rejected</span>
                              ) : (
                                <span className="cert-pill none">Not Requested</span>
                              )}
                            </td>
                          )}
                          <td className="role-actions">
                            <button type="button" className="role-primary" disabled={loadingDetail}
                              onClick={() => openStudentDocument(student.studentId, 'form')}>
                              Print Form
                            </button>
                            <button type="button" className="idcard-btn" disabled={loadingDetail}
                              onClick={() => openStudentDocument(student.studentId, 'idcard')}>
                              ID Card
                            </button>
                            {canUseCertificates && (!certStatus || certStatus === 'Rejected') && (
                              <button type="button" className="cert-btn request" disabled={certBusyId === student.studentId}
                                onClick={() => handleRequestCertificate(student)}>
                                {certBusyId === student.studentId ? 'Requesting…' : 'Request Certificate'}
                              </button>
                            )}
                            {isAdminOrSuper && certStatus === 'Pending' && student.certificateRequestId && (
                              <>
                                <button type="button" className="cert-btn approve" disabled={certBusyId === student.certificateRequestId}
                                  onClick={() => handleReviewCertificate(student.certificateRequestId, true, student.fullName)}>
                                  Approve
                                </button>
                                <button type="button" className="delete-role" disabled={certBusyId === student.certificateRequestId}
                                  onClick={() => handleReviewCertificate(student.certificateRequestId, false, student.fullName)}>
                                  Reject
                                </button>
                              </>
                            )}
                            {isAdminOrSuper && certStatus === 'Approved' && student.certificateRequestId && (
                              <button type="button" className="cert-btn issue"
                                onClick={() => openIssueModal({
                                  certificateRequestId: student.certificateRequestId,
                                  studentName: student.fullName,
                                  admissionNumber: student.admissionNumber,
                                  courseName: student.courseName,
                                  branchName: student.branchName,
                                })}>
                                Upload / Generate
                              </button>
                            )}
                            {canUseCertificates && certStatus === 'Issued' && student.certificateRequestId && (
                              <button type="button" className="cert-btn download"
                                onClick={() => handleDownloadCertificate(student.certificateRequestId, student.certificateFileName)}>
                                Download Certificate
                              </button>
                            )}
                          </td>
                        </tr>
                      )
                    })}
                  </tbody>
                </table>
              </div>

              <PaginationBar
                page={result.page}
                pageSize={result.pageSize}
                totalCount={result.totalCount}
                totalPages={result.totalPages}
                onPageChange={setPage}
                label="Registration pagination"
              />
            </>
          )}
        </div>
      )}

      {canUseCertificates && activeTab === 'certificates' && (
        <div className="no-print">
          {certLoading ? <p className="role-state">Loading certificate requests…</p> : certRequests.length === 0 ? (
            <p className="role-state">No certificate requests found.</p>
          ) : (
            <div className="table-responsive">
              <table className="table align-middle">
                <thead>
                  <tr>
                    <th>Student</th>
                    <th>Course</th>
                    <th>Branch</th>
                    <th>Requested</th>
                    <th>Status</th>
                    <th>Certificate No.</th>
                    <th>Actions</th>
                  </tr>
                </thead>
                <tbody>
                  {certRequests.map((req) => (
                    <tr key={req.certificateRequestId}>
                      <td>
                        <b>{req.studentName}</b>
                        <small>{req.registrationNumber ? `${req.registrationNumber} • ` : ''}{req.admissionNumber}</small>
                      </td>
                      <td>{req.courseName ? `${req.courseName} (${req.courseCode})` : '—'}</td>
                      <td>{req.branchName} ({req.branchCode})</td>
                      <td>
                        {req.requestedByName}
                        <small>{formatDate(req.requestedAt)}</small>
                      </td>
                      <td>
                        <span className={`cert-pill ${req.status.toLowerCase()}`}>
                          {req.status === 'Pending' ? 'Pending Approval' : req.status}
                        </span>
                      </td>
                      <td>
                        <strong>{req.certificateNumber || '—'}</strong>
                        {req.verificationKey && <small className="cert-key-label">Key: {req.verificationKey}</small>}
                        {req.certificateSource && <small>{req.certificateSource}</small>}
                      </td>
                      <td className="role-actions">
                        {isAdminOrSuper && req.status === 'Pending' && (
                          <>
                            <button type="button" className="cert-btn approve" disabled={certBusyId === req.certificateRequestId}
                              onClick={() => handleReviewCertificate(req.certificateRequestId, true, req.studentName)}>
                              Approve
                            </button>
                            <button type="button" className="delete-role" disabled={certBusyId === req.certificateRequestId}
                              onClick={() => handleReviewCertificate(req.certificateRequestId, false, req.studentName)}>
                              Reject
                            </button>
                          </>
                        )}
                        {isAdminOrSuper && req.status === 'Approved' && (
                          <button type="button" className="cert-btn issue" onClick={() => openIssueModal(req)}>
                            Upload / Generate
                          </button>
                        )}
                        {req.status === 'Issued' && (
                          <button type="button" className="cert-btn download"
                            onClick={() => handleDownloadCertificate(req.certificateRequestId, req.certificateFileName)}>
                            Download Certificate
                          </button>
                        )}
                        {!isAdminOrSuper && req.status === 'Pending' && (
                          <small>Awaiting Admin approval</small>
                        )}
                        {!isAdminOrSuper && req.status === 'Approved' && (
                          <small>Approved (Admin will issue)</small>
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

      {printingForm && (
        <div className="admission-modal-backdrop" role="dialog" aria-modal="true" aria-label="Printable Admission Form">
          <div className="admission-modal-shell">
            <div className="admission-modal-actions no-print">
              <strong>Admission Form Preview — {printingForm.registrationNumber || printingForm.admissionNumber}</strong>
              <div>
                <button type="button" className="role-primary" onClick={() => window.print()}>Print Admission Form</button>
                <button type="button" onClick={() => setPrintingForm(null)}>Close</button>
              </div>
            </div>

            <div className="printable-admission-form" id="printable-admission-form">
              <header className="print-form-header">
                <div>
                  <span className="print-org-badge">GYANODAYA ACADEMY</span>
                  <h2>STUDENT ADMISSION FORM</h2>
                  <p>{printingForm.branchName} ({printingForm.branchCode}){printingForm.branchAddress ? ` • ${printingForm.branchAddress}` : ''}</p>
                  {printingForm.branchPhone && <p>Contact: {printingForm.branchPhone}</p>}
                </div>
                <div className="print-photo-box">
                  {printingForm.photoDataUrl ? (
                    <img src={printingForm.photoDataUrl} alt={`${printingForm.fullName} photograph`} />
                  ) : (
                    <span>Passport Photo</span>
                  )}
                </div>
              </header>

              <table className="print-kv-table print-meta-table">
                <tbody>
                  <tr>
                    <td><small>Redg No.</small><strong>{printingForm.registrationNumber || '—'}</strong></td>
                    <td><small>Admission No.</small><strong>{printingForm.admissionNumber}</strong></td>
                    <td><small>Admission Date</small><strong>{formatDate(printingForm.admissionDate || printingForm.createdAt)}</strong></td>
                    <td><small>Registered Under</small><strong>{printingForm.registeredUnder || '—'}</strong></td>
                    <td><small>Sheet No.</small><strong>{printingForm.sheetNo || '—'}</strong></td>
                  </tr>
                </tbody>
              </table>

              <div className="print-section">
                <h3>1. Student Personal Details</h3>
                <table className="print-kv-table">
                  <tbody>
                    <tr>
                      <th>Student Name</th>
                      <td>{[printingForm.title, printingForm.fullName].filter(Boolean).join(' ')}</td>
                      <th>Gender</th>
                      <td>{printingForm.gender || '—'}</td>
                    </tr>
                    <tr>
                      <th>Father Name</th>
                      <td>{printingForm.fatherName || '—'}</td>
                      <th>Mother Name</th>
                      <td>{printingForm.motherName || '—'}</td>
                    </tr>
                    <tr>
                      <th>Relationship</th>
                      <td>{printingForm.relationship || '—'}</td>
                      <th>Date of Birth</th>
                      <td>{formatDate(printingForm.dateOfBirth)}</td>
                    </tr>
                    <tr>
                      <th>Category</th>
                      <td>{printingForm.category || '—'}</td>
                      <th>Aadhaar No.</th>
                      <td>{printingForm.maskedAadhaar || '—'}</td>
                    </tr>
                  </tbody>
                </table>
              </div>

              <div className="print-section">
                <h3>2. Course &amp; Fee Details</h3>
                <table className="print-kv-table">
                  <tbody>
                    <tr>
                      <th>Course</th>
                      <td colSpan={3}>{printingForm.courseName ? `${printingForm.courseName} (${printingForm.courseCode})` : '—'}</td>
                    </tr>
                    <tr>
                      <th>Duration</th>
                      <td>{printingForm.durationMonths ? `${printingForm.durationMonths} Months` : '—'}</td>
                      <th>Batch</th>
                      <td>{printingForm.batchName || 'Not Assigned'}</td>
                    </tr>
                    <tr>
                      <th>Learning Mode</th>
                      <td>{printingForm.learningMode || '—'}</td>
                      <th>Higher Education</th>
                      <td>{printingForm.higherEducation || '—'}</td>
                    </tr>
                    <tr>
                      <th>Course Fee</th>
                      <td><strong>{formatMoney(printingForm.courseFee)}</strong></td>
                      <th>Branch</th>
                      <td>{printingForm.branchName} ({printingForm.branchCode})</td>
                    </tr>
                    <tr>
                      <th>Admission Amount</th>
                      <td>{formatMoney(printingForm.admissionAmount ?? 0)}</td>
                      <th>Monthly Amount</th>
                      <td><strong>{formatMoney(printingForm.monthlyAmount ?? 0)}</strong></td>
                    </tr>
                  </tbody>
                </table>
              </div>

              <div className="print-section">
                <h3>3. Contact &amp; Address Details</h3>
                <table className="print-kv-table">
                  <tbody>
                    <tr>
                      <th>Email</th>
                      <td>{printingForm.email || '—'}</td>
                      <th>Mobile</th>
                      <td>{printingForm.phone || '—'}</td>
                    </tr>
                    <tr>
                      <th>Guardian Mobile</th>
                      <td>{printingForm.guardianPhone || '—'}</td>
                      <th>Pin Code</th>
                      <td>{printingForm.pinCode || '—'}</td>
                    </tr>
                    <tr>
                      <th>Full Address</th>
                      <td colSpan={3}>{printingForm.address || '—'}</td>
                    </tr>
                    <tr>
                      <th>District / State</th>
                      <td>{[printingForm.district, printingForm.state].filter(Boolean).join(', ') || '—'}</td>
                      <th>Country</th>
                      <td>{printingForm.country || 'India'}</td>
                    </tr>
                  </tbody>
                </table>
              </div>

              <div className="print-declaration">
                <p><strong>Declaration:</strong> I hereby declare that the particulars furnished above are true and correct to the best of my knowledge, and I agree to abide by the rules and regulations of Gyanodaya Academy.</p>
                <div className="print-signatures">
                  <div className="print-sig-wrap">
                    <div className="print-sig-media">
                      {printingForm.signatureDataUrl && (
                        <img src={printingForm.signatureDataUrl} alt={`${printingForm.fullName} signature`} />
                      )}
                    </div>
                    <div className="print-sig-line">Student Signature</div>
                  </div>
                  <div className="print-sig-wrap">
                    <div className="print-sig-media" />
                    <div className="print-sig-line">Authorized Signatory / Counselor</div>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>
      )}

      {idCardStudent && (
        <div className="admission-modal-backdrop" role="dialog" aria-modal="true" aria-label="Student ID Card Generator">
          <div className="admission-modal-shell idcard-modal-shell">
            <div className="admission-modal-actions no-print">
              <strong>Student ID Card — {idCardStudent.registrationNumber || idCardStudent.admissionNumber}</strong>
              <div>
                <button type="button" className="role-primary" onClick={() => window.print()}>Print ID Card</button>
                <button type="button" onClick={() => setIdCardStudent(null)}>Close</button>
              </div>
            </div>

            <div className="printable-id-card" id="printable-id-card">
              <div className="id-card-grid">
                <div className="id-card-face id-card-front">
                  <div className="id-card-banner">
                    <span className="id-card-crest">G</span>
                    <div>
                      <strong>GYANODAYA ACADEMY</strong>
                      <small>STUDENT IDENTITY CARD • {idCardStudent.branchCode}</small>
                    </div>
                  </div>
                  <div className="id-card-body">
                    <div className="id-card-photo">
                      {idCardStudent.photoDataUrl ? (
                        <img src={idCardStudent.photoDataUrl} alt={`${idCardStudent.fullName}`} />
                      ) : (
                        <span>PHOTO</span>
                      )}
                    </div>
                    <div className="id-card-info">
                      <h4>{[idCardStudent.title, idCardStudent.fullName].filter(Boolean).join(' ')}</h4>
                      <p className="id-card-course">{idCardStudent.courseName ? `${idCardStudent.courseName} (${idCardStudent.courseCode})` : 'Student'}</p>
                      <dl className="id-card-dl">
                        <div><dt>Redg No.</dt><dd>{idCardStudent.registrationNumber || '—'}</dd></div>
                        <div><dt>Adm No.</dt><dd>{idCardStudent.admissionNumber}</dd></div>
                        <div><dt>DOB</dt><dd>{formatDate(idCardStudent.dateOfBirth)}</dd></div>
                        <div><dt>Mobile</dt><dd>{idCardStudent.phone || '—'}</dd></div>
                        <div><dt>Mode</dt><dd>{idCardStudent.learningMode || '—'}</dd></div>
                      </dl>
                    </div>
                  </div>
                  <div className="id-card-footer">
                    <div className="id-card-sig">
                      {idCardStudent.signatureDataUrl && (
                        <img src={idCardStudent.signatureDataUrl} alt="Student signature" />
                      )}
                      <span>Student Sign</span>
                    </div>
                    <div className="id-card-sig">
                      <span>Authorized Sign</span>
                    </div>
                  </div>
                </div>

                <div className="id-card-face id-card-back">
                  <div className="id-card-back-header">
                    <strong>STUDENT INFORMATION &amp; INSTRUCTIONS</strong>
                  </div>
                  <div className="id-card-back-body">
                    <p><strong>Father / Guardian:</strong> {idCardStudent.fatherName || '—'}</p>
                    <p><strong>Emergency Contact:</strong> {idCardStudent.guardianPhone || idCardStudent.phone || '—'}</p>
                    <p><strong>Address:</strong> {[idCardStudent.address, idCardStudent.district, idCardStudent.state, idCardStudent.pinCode].filter(Boolean).join(', ') || '—'}</p>
                    <p><strong>Branch:</strong> {idCardStudent.branchName} ({idCardStudent.branchCode})</p>
                    <p><strong>Admission Date:</strong> {formatDate(idCardStudent.admissionDate || idCardStudent.createdAt)}</p>
                    <div className="id-card-note">
                      This card is the property of Gyanodaya Academy and must be presented on demand. If found, please return to {idCardStudent.branchName}.
                    </div>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>
      )}

      {issueTarget && (
        <div className="admission-modal-backdrop" role="dialog" aria-modal="true" aria-label="Upload or Generate Certificate">
          <div className="admission-modal-shell cert-issue-shell">
            <div className="admission-modal-actions">
              <strong>Issue Certificate — {issueTarget.studentName} ({issueTarget.admissionNumber})</strong>
              <div>
                <button type="button" onClick={() => setIssueTarget(null)}>Close</button>
              </div>
            </div>
            <div className="cert-issue-grid">
              <div className="cert-issue-card">
                <small>Option 1 — Auto-Generate</small>
                <h3>Generate Official Certificate PDF</h3>
                <p>Creates a formatted Gyanodaya Academy A4 certificate PDF with student, course, and branch details.</p>
                <label className="cert-note-field">
                  <span>Grade / Performance Note (optional)</span>
                  <input maxLength={120} placeholder="e.g. Grade A+ / First Division"
                    value={performanceNote} onChange={(e) => setPerformanceNote(e.target.value)} />
                </label>
                <button type="button" className="cert-btn issue" disabled={issuingCert} onClick={handleGenerateCertificate}>
                  {issuingCert ? 'Generating…' : 'Generate Certificate PDF'}
                </button>
              </div>

              <form className="cert-issue-card" onSubmit={handleUploadCertificate}>
                <small>Option 2 — Manual Upload</small>
                <h3>Upload Certificate File</h3>
                <p>Upload a scanned or custom signed certificate (PDF, PNG, or JPEG up to 10 MB).</p>
                <label className="cert-note-field">
                  <span>Certificate File (PDF/PNG/JPEG) *</span>
                  <input key={uploadCertKey} type="file"
                    accept="application/pdf,image/png,image/jpeg,.pdf,.png,.jpg,.jpeg"
                    required
                    onChange={(e) => setUploadCertFile(e.target.files?.[0] || null)} />
                </label>
                <button type="submit" className="role-primary" disabled={issuingCert}>
                  {issuingCert ? 'Uploading…' : 'Upload Certificate'}
                </button>
              </form>
            </div>
          </div>
        </div>
      )}
    </section>
  )
}

const emptyFranchiseBranch = () => ({
  branchName: '',
  branchCode: '',
  branchCity: '',
  branchPhone: '',
  branchEmail: '',
  branchAddress: '',
})

async function submitFranchiseWithBranch({
  token, fullName, userName, email, password, roleIds, branchForm, pdfFile,
}) {
  if (!pdfFile) {
    throw new Error('Upload all franchise documentation merged into a single PDF file.')
  }
  const formData = new FormData()
  formData.append('FullName', fullName)
  formData.append('UserName', userName)
  if (email) formData.append('Email', email)
  formData.append('Password', password)
  formData.append('BranchName', branchForm.branchName)
  formData.append('BranchCode', branchForm.branchCode)
  if (branchForm.branchAddress) formData.append('BranchAddress', branchForm.branchAddress)
  if (branchForm.branchCity) formData.append('BranchCity', branchForm.branchCity)
  if (branchForm.branchPhone) formData.append('BranchPhone', branchForm.branchPhone)
  if (branchForm.branchEmail) formData.append('BranchEmail', branchForm.branchEmail)
  roleIds.forEach((id) => formData.append('RoleIds', String(id)))
  formData.append('DocumentationPdf', pdfFile)

  return requestJson(token, '/api/v1/users/franchise', {
    method: 'POST',
    body: formData,
  })
}

async function fetchFranchisePdfBlobUrl(token, branchId) {
  const response = await apiFetch(token, `/api/v1/users/franchise-document/${branchId}`)
  if (!response.ok) {
    const body = await response.json().catch(() => ({}))
    throw new Error(body.message || `Unable to load franchise PDF (${response.status}).`)
  }
  const blob = await response.blob()
  return URL.createObjectURL(blob)
}

function FranchiseBranchFields({ branchForm, onChange, pdfFile, onPdfSelect, pdfInputKey, onError }) {
  function handleFileChange(event) {
    const file = event.target.files?.[0] || null
    if (!file) {
      onPdfSelect(null)
      return
    }
    const isPdf = file.type === 'application/pdf' || file.name.toLowerCase().endsWith('.pdf')
    if (!isPdf) {
      onError?.('Please select a single consolidated .pdf file containing all franchise documents.')
      event.target.value = ''
      onPdfSelect(null)
      return
    }
    if (file.size > 10_000_000) {
      onError?.('Combined documentation PDF must not exceed 10 MB.')
      event.target.value = ''
      onPdfSelect(null)
      return
    }
    onError?.('')
    onPdfSelect(file)
  }

  return (
    <div className="rbac-franchise-box">
      <div className="rbac-franchise-box-head">
        <strong>New Franchise Branch &amp; Consolidated Documentation (PDF)</strong>
        <small>Creating a Franchisee provisions their new branch center. Merge all required documents (ID, agreement, center photos, NOC) into one single PDF file.</small>
      </div>
      <div className="rbac-franchise-grid">
        <label>Branch / Center Name *
          <input required maxLength={150} placeholder="e.g. Cuttack Main Center"
            value={branchForm.branchName} onChange={(e) => onChange({ ...branchForm, branchName: e.target.value })} />
        </label>
        <label>Branch Code *
          <input required maxLength={30} placeholder="e.g. CTC-001"
            value={branchForm.branchCode} onChange={(e) => onChange({ ...branchForm, branchCode: e.target.value.toUpperCase() })} />
        </label>
        <label>City
          <input maxLength={100} placeholder="e.g. Cuttack"
            value={branchForm.branchCity} onChange={(e) => onChange({ ...branchForm, branchCity: e.target.value })} />
        </label>
        <label>Branch Phone
          <input maxLength={30} placeholder="Center phone"
            value={branchForm.branchPhone} onChange={(e) => onChange({ ...branchForm, branchPhone: e.target.value })} />
        </label>
        <label>Branch Email
          <input type="email" maxLength={255} placeholder="center@gyanodaya.edu"
            value={branchForm.branchEmail} onChange={(e) => onChange({ ...branchForm, branchEmail: e.target.value })} />
        </label>
        <label className="wide">Branch Address
          <input maxLength={500} placeholder="Full center street address"
            value={branchForm.branchAddress} onChange={(e) => onChange({ ...branchForm, branchAddress: e.target.value })} />
        </label>
      </div>
      <div className="rbac-pdf-uploader">
        <label>Consolidated Franchise Documentation PDF (Single File) *</label>
        <input key={pdfInputKey} type="file" accept="application/pdf,.pdf" required onChange={handleFileChange} />
        <small>Only a single `.pdf` file is accepted (max 10 MB).</small>
        {pdfFile && (
          <span className="rbac-pdf-selected">
            Attached: {pdfFile.name} ({(pdfFile.size / 1024).toFixed(1)} KB)
          </span>
        )}
      </div>
    </div>
  )
}

function FranchiseDocModal({ preview, onClose }) {
  if (!preview) return null
  return (
    <div className="admission-modal-backdrop" role="dialog" aria-modal="true" aria-label="Franchise Documentation PDF">
      <div className="admission-modal-shell franchise-doc-modal-shell">
        <div className="admission-modal-actions">
          <strong>{preview.title} — {preview.fileName}</strong>
          <div>
            <a className="btn-excel" href={preview.url} download={preview.fileName}>Download PDF</a>
            <button type="button" onClick={onClose}>Close</button>
          </div>
        </div>
        <iframe title={preview.fileName} src={preview.url} className="franchise-doc-frame" />
      </div>
    </div>
  )
}

function UsersStaffSection({ token, permissions = [] }) {
  const [context, setContext] = useState({ actorTier: '', allowedRoles: [], branches: [], users: [] })
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [success, setSuccess] = useState('')

  const [fullName, setFullName] = useState('')
  const [userName, setUserName] = useState('')
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [branchId, setBranchId] = useState('')
  const [selectedRoleIds, setSelectedRoleIds] = useState([])
  const [creating, setCreating] = useState(false)

  const [editingUser, setEditingUser] = useState(null)
  const [editingRoleIds, setEditingRoleIds] = useState([])
  const [savingRoles, setSavingRoles] = useState(false)

  const [branchForm, setBranchForm] = useState(emptyFranchiseBranch)
  const [pdfFile, setPdfFile] = useState(null)
  const [pdfInputKey, setPdfInputKey] = useState(0)
  const [docPreview, setDocPreview] = useState(null)

  const canAdd = permissions.includes('Add')
  const canEdit = permissions.includes('Edit')
  const isFranchiseCreation = context.actorTier === 'Admin'

  const request = useCallback((path, options = {}) => requestJson(token, path, options), [token])

  useEffect(() => {
    let active = true
    request('/api/v1/users/context')
      .then((data) => {
        if (!active) return
        setContext(data)
        if (data.branches?.length) {
          setBranchId((prev) => prev || String(data.branches[0].branchId))
        }
        if (data.allowedRoles?.length === 1) {
          setSelectedRoleIds([data.allowedRoles[0].roleId])
        }
      })
      .catch((requestError) => { if (active) setError(requestError.message) })
      .finally(() => { if (active) setLoading(false) })
    return () => { active = false }
  }, [request])

  async function reloadContext() {
    const data = await request('/api/v1/users/context')
    setContext(data)
  }

  function toggleRole(roleId) {
    setSelectedRoleIds((prev) =>
      prev.includes(roleId) ? prev.filter((id) => id !== roleId) : [...prev, roleId])
  }

  async function createAccount(event) {
    event.preventDefault()
    if (selectedRoleIds.length === 0) {
      setError('Select at least one role.')
      return
    }
    setCreating(true)
    setError('')
    setSuccess('')
    try {
      if (isFranchiseCreation) {
        await submitFranchiseWithBranch({
          token,
          fullName,
          userName,
          email,
          password,
          roleIds: selectedRoleIds,
          branchForm,
          pdfFile,
        })
        setSuccess(`Created franchisee "${userName.trim()}" and new branch "${branchForm.branchName.trim()} (${branchForm.branchCode.trim().toUpperCase()})".`)
        setBranchForm(emptyFranchiseBranch())
        setPdfFile(null)
        setPdfInputKey((k) => k + 1)
      } else {
        await request('/api/v1/users', {
          method: 'POST',
          body: JSON.stringify({
            fullName,
            userName,
            email: email || null,
            password,
            branchId: branchId ? Number(branchId) : null,
            isActive: true,
            roleIds: selectedRoleIds,
          }),
        })
        setSuccess(`Created account "${userName.trim()}".`)
      }
      setFullName('')
      setUserName('')
      setEmail('')
      setPassword('')
      setSelectedRoleIds(context.allowedRoles?.length === 1 ? [context.allowedRoles[0].roleId] : [])
      await reloadContext()
    } catch (requestError) {
      setError(requestError.message)
    } finally {
      setCreating(false)
    }
  }

  async function openFranchisePdf(targetUser) {
    setError('')
    try {
      const url = await fetchFranchisePdfBlobUrl(token, targetUser.branchId)
      setDocPreview((prev) => {
        if (prev?.url) URL.revokeObjectURL(prev.url)
        return {
          url,
          title: targetUser.branchName || targetUser.fullName,
          fileName: targetUser.franchiseDocumentName || `${targetUser.branchCode || 'franchise'}-docs.pdf`,
        }
      })
    } catch (requestError) {
      setError(requestError.message)
    }
  }

  function closeDocPreview() {
    setDocPreview((prev) => {
      if (prev?.url) URL.revokeObjectURL(prev.url)
      return null
    })
  }

  async function saveEditedRoles(event) {
    event.preventDefault()
    if (!editingUser || editingRoleIds.length === 0) {
      setError('Select at least one role.')
      return
    }
    setSavingRoles(true)
    setError('')
    setSuccess('')
    try {
      await request(`/api/v1/users/${editingUser.userId}/roles`, {
        method: 'PUT',
        body: JSON.stringify({ roleIds: editingRoleIds }),
      })
      setSuccess(`Updated roles for "@${editingUser.userName}".`)
      setEditingUser(null)
      await reloadContext()
    } catch (requestError) {
      setError(requestError.message)
    } finally {
      setSavingRoles(false)
    }
  }

  async function toggleActive(targetUser) {
    setError('')
    setSuccess('')
    try {
      await request(`/api/v1/users/${targetUser.userId}/status`, {
        method: 'PUT',
        body: JSON.stringify({ isActive: !targetUser.isActive }),
      })
      setSuccess(`${targetUser.isActive ? 'Deactivated' : 'Activated'} "@${targetUser.userName}".`)
      await reloadContext()
    } catch (requestError) {
      setError(requestError.message)
    }
  }

  async function unlockAccount(targetUser) {
    setError('')
    setSuccess('')
    try {
      await request(`/api/v1/users/${targetUser.userId}/unlock`, { method: 'POST' })
      setSuccess(`Unlocked "@${targetUser.userName}".`)
      await reloadContext()
    } catch (requestError) {
      setError(requestError.message)
    }
  }

  const tierLabel = context.actorTier === 'SuperAdmin'
    ? 'Super Admin — Can add Admins, Franchise Owners, and all staff roles'
    : context.actorTier === 'Admin'
      ? 'Admin — Entitled to add & manage Franchise Owner accounts'
      : context.actorTier === 'FranchiseOwner'
        ? 'Franchise Owner — Entitled to add & manage branch staff accounts'
        : 'User & Staff access'

  const createHeading = context.actorTier === 'Admin'
    ? 'Add Franchisee & New Branch (PDF Docs)'
    : context.actorTier === 'FranchiseOwner'
      ? 'Add Staff Member'
      : 'Add User / Franchise Owner / Staff'

  const sectionHeading = context.actorTier === 'Admin'
    ? 'Franchise Owner Accounts'
    : context.actorTier === 'FranchiseOwner'
      ? 'Branch Staff Accounts'
      : 'Role Management — Accounts'

  return (
    <section className="panel role-management">
      <div className="panel-header">
        <div>
          <small>Role &amp; account hierarchy</small>
          <h2>{sectionHeading}</h2>
        </div>
        <span className="role-count">{context.users.length} accounts</span>
      </div>

      <p className="role-intro">{tierLabel}</p>
      {error && <div className="login-error" role="alert">{error}</div>}
      {success && <div className="registration-success" role="status">{success}</div>}

      {canAdd && context.allowedRoles.length > 0 && (
        <form className="role-form rbac-add-user-form" onSubmit={createAccount}>
          <h3>{createHeading}</h3>
          <div className="rbac-user-form-grid">
            <label>Full Name<input required maxLength={150} placeholder="Full name" value={fullName} onChange={(e) => setFullName(e.target.value)} /></label>
            <label>Username<input required maxLength={100} placeholder="Login username" value={userName} onChange={(e) => setUserName(e.target.value)} /></label>
            <label>Email<input type="email" maxLength={255} placeholder="Email (optional)" value={email} onChange={(e) => setEmail(e.target.value)} /></label>
            <label>Password<input type="password" required minLength={8} autoComplete="new-password" placeholder="Min 8 characters" value={password} onChange={(e) => setPassword(e.target.value)} /></label>
            {!isFranchiseCreation && (
              <label>Branch
                <select value={branchId} disabled={context.actorTier === 'FranchiseOwner'} onChange={(e) => setBranchId(e.target.value)}>
                  {context.branches.map((branch) => (
                    <option key={branch.branchId} value={branch.branchId}>{branch.branchName} ({branch.branchCode})</option>
                  ))}
                </select>
              </label>
            )}
          </div>
          {isFranchiseCreation && (
            <FranchiseBranchFields
              branchForm={branchForm}
              onChange={setBranchForm}
              pdfFile={pdfFile}
              onPdfSelect={setPdfFile}
              pdfInputKey={pdfInputKey}
              onError={setError}
            />
          )}
          <div className="rbac-role-picker">
            <span>Assign Role{context.allowedRoles.length > 1 ? 's' : ''}:</span>
            <div className="rbac-role-chips">
              {context.allowedRoles.map((role) => {
                const checked = selectedRoleIds.includes(role.roleId)
                return (
                  <button type="button" key={role.roleId}
                    className={`role-chip ${checked ? 'selected' : ''}`}
                    onClick={() => toggleRole(role.roleId)}>
                    {role.roleName}
                  </button>
                )
              })}
            </div>
          </div>
          <div className="role-form-actions">
            <button type="submit" className="role-primary" disabled={creating}>
              {creating ? 'Creating…' : createHeading}
            </button>
          </div>
        </form>
      )}

      {loading ? <p className="role-state">Loading managed accounts…</p> : context.users.length === 0 ? (
        <p className="role-state">No accounts found in your management scope yet.</p>
      ) : (
        <div className="table-responsive">
          <table className="table role-table align-middle">
            <thead>
              <tr><th>Name</th><th>Username</th><th>Branch</th><th>Roles</th><th>Status</th><th>Actions</th></tr>
            </thead>
            <tbody>
              {context.users.map((u) => (
                <tr key={u.userId}>
                  <td><strong>{u.fullName}</strong><small>{u.email || '—'}</small></td>
                  <td>@{u.userName}</td>
                  <td>{u.branchName ? `${u.branchName}${u.branchCode ? ` (${u.branchCode})` : ''}` : 'All Branches'}</td>
                  <td>{u.roleNames || '—'}</td>
                  <td>
                    <span className={`status ${u.isLocked ? 'pending' : u.isActive ? '' : 'pending'}`}>
                      {u.isLocked ? 'Locked' : u.isActive ? 'Active' : 'Inactive'}
                    </span>
                  </td>
                  <td className="role-actions">
                    {u.hasFranchiseDocument && u.branchId && (
                      <button type="button" onClick={() => openFranchisePdf(u)}>
                        View PDF
                      </button>
                    )}
                    {canEdit && context.allowedRoles.length > 1 && (
                      <button type="button" onClick={() => { setEditingUser(u); setEditingRoleIds(u.roleIds || []) }}>
                        Edit Roles
                      </button>
                    )}
                    {canEdit && (
                      <button type="button" onClick={() => toggleActive(u)}>
                        {u.isActive ? 'Deactivate' : 'Activate'}
                      </button>
                    )}
                    {canEdit && u.isLocked && (
                      <button type="button" className="role-primary" onClick={() => unlockAccount(u)}>
                        Unlock
                      </button>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}

      {editingUser && (
        <div className="admission-modal-backdrop" role="dialog" aria-modal="true" aria-label="Edit User Roles">
          <div className="admission-modal-shell enquiry-edit-shell">
            <div className="admission-modal-actions">
              <strong>Edit Roles — {editingUser.fullName} (@{editingUser.userName})</strong>
              <div>
                <button type="button" onClick={() => setEditingUser(null)}>Close</button>
              </div>
            </div>
            <form className="enquiry-form enquiry-modal-form" onSubmit={saveEditedRoles}>
              <div className="rbac-role-picker">
                <span>Allowed Roles:</span>
                <div className="rbac-role-chips">
                  {context.allowedRoles.map((role) => {
                    const checked = editingRoleIds.includes(role.roleId)
                    return (
                      <button type="button" key={role.roleId}
                        className={`role-chip ${checked ? 'selected' : ''}`}
                        onClick={() => setEditingRoleIds((prev) => checked ? prev.filter((id) => id !== role.roleId) : [...prev, role.roleId])}>
                        {role.roleName}
                      </button>
                    )
                  })}
                </div>
              </div>
              <div className="enquiry-actions">
                <button type="submit" className="enquiry-submit" disabled={savingRoles}>
                  {savingRoles ? 'Saving…' : 'Save Roles'}
                </button>
                <button type="button" className="enquiry-cancel" onClick={() => setEditingUser(null)}>Cancel</button>
              </div>
            </form>
          </div>
        </div>
      )}

      <FranchiseDocModal preview={docPreview} onClose={closeDocPreview} />
    </section>
  )
}

function ModulePage({ page, token, user, permissions, onNavigate }) {
  if (page === 'Role Management') return null
  if (page === 'Master Data') return <MasterDataPage token={token} user={user} permissions={permissions} />
  if (page === 'Student Enquiry') return <StudentEnquiryPage token={token} permissions={permissions} onNavigate={onNavigate} />
  if (page === 'View Enquiry') return <ViewEnquiryPage token={token} permissions={permissions} />
  if (page === 'Student Registration') return <StudentRegistration token={token} user={user} />
  if (page === 'View Registration') return <ViewRegistrationPage token={token} user={user} />
  return (
    <section className="panel module-panel module-empty">
      <span className="module-icon">{menuItems.find((item) => item.label === page)?.icon}</span>
      <h2>{page} workspace</h2>
      <p>This section is ready for navigation.</p>
    </section>
  )
}

function StudentEnquiryPage({ token, permissions = [], onNavigate }) {
  const [courses, setCourses] = useState([])
  const [error, setError] = useState('')
  const [success, setSuccess] = useState('')
  const [saving, setSaving] = useState(false)

  const [studentName, setStudentName] = useState('')
  const [courseId, setCourseId] = useState('')
  const [mobileNumber, setMobileNumber] = useState('')
  const [alternativeMobileNumber, setAlternativeMobileNumber] = useState('')
  const [email, setEmail] = useState('')
  const [address, setAddress] = useState('')
  const [remarks, setRemarks] = useState('')

  const canAdd = permissions.includes('Add')

  useEffect(() => {
    let active = true
    getApiData(token, '/api/v1/enquiries/courses')
      .then((courseRows) => {
        if (!active) return
        setCourses(courseRows)
        if (courseRows.length > 0) {
          setCourseId((prev) => prev || String(courseRows[0].courseId))
        }
      })
      .catch((requestError) => { if (active) setError(requestError.message) })
    return () => { active = false }
  }, [token])

  function resetForm() {
    setStudentName('')
    setCourseId(courses[0]?.courseId ? String(courses[0].courseId) : '')
    setMobileNumber('')
    setAlternativeMobileNumber('')
    setEmail('')
    setAddress('')
    setRemarks('')
  }

  async function submitEnquiry(event) {
    event.preventDefault()
    setSaving(true)
    setError('')
    setSuccess('')
    try {
      await requestJson(token, '/api/v1/enquiries', {
        method: 'POST',
        body: JSON.stringify({
          courseId: Number(courseId),
          studentName,
          mobileNumber,
          alternativeMobileNumber: alternativeMobileNumber || null,
          email,
          address,
          remarks,
        }),
      })
      setSuccess('Student enquiry added successfully.')
      resetForm()
    } catch (requestError) {
      setError(requestError.message)
    } finally {
      setSaving(false)
    }
  }

  return (
    <section className="panel enquiry-panel">
      <div className="enquiry-toolbar">
        <div className="enquiry-toolbar-left">
          <button type="button" className="enquiry-add-badge" onClick={() => { resetForm(); setError(''); setSuccess('') }}>
            Add New
          </button>
          <div>
            <small>Admissions pipeline</small>
            <h2>Student Enquiry</h2>
          </div>
        </div>
        <div className="enquiry-toolbar-right">
          <button type="button" className="role-primary enquiry-view-link" onClick={() => onNavigate?.('View Enquiry')}>
            View All Enquiries
          </button>
        </div>
      </div>

      {error && <div className="login-error" role="alert">{error}</div>}
      {success && <div className="registration-success" role="status">{success}</div>}

      {!canAdd ? (
        <div className="registration-info">Your role does not have permission to create new student enquiries.</div>
      ) : (
        <form className="enquiry-form" onSubmit={submitEnquiry}>
          <div className="enquiry-grid">
            <label className="enquiry-full">
              <span>Name <b>*</b></span>
              <input
                required
                maxLength={150}
                placeholder="Enter Student Name"
                value={studentName}
                onChange={(event) => setStudentName(event.target.value)}
              />
            </label>

            <label className="enquiry-full">
              <span>Course <b>*</b></span>
              <select
                required
                value={courseId}
                disabled={courses.length === 0}
                onChange={(event) => setCourseId(event.target.value)}>
                <option value="" disabled>{courses.length === 0 ? 'No active courses available' : 'Select Course'}</option>
                {courses.map((course) => (
                  <option key={course.courseId} value={course.courseId}>
                    {course.courseName} - {course.courseCode}
                  </option>
                ))}
              </select>
            </label>

            <label>
              <span>Mobile Number <b>*</b></span>
              <input
                type="tel"
                required
                pattern="\+?[0-9]{10,15}"
                placeholder="Enter Student Mobile Number"
                value={mobileNumber}
                onChange={(event) => setMobileNumber(event.target.value)}
              />
            </label>

            <label>
              <span>Alternative Mobile Number (optional)</span>
              <input
                type="tel"
                pattern="\+?[0-9]{10,15}"
                placeholder="Enter Student Alternative Mobile Number"
                value={alternativeMobileNumber}
                onChange={(event) => setAlternativeMobileNumber(event.target.value)}
              />
            </label>

            <label>
              <span>Email <b>*</b></span>
              <input
                type="email"
                required
                maxLength={255}
                placeholder="Enter Student Email"
                value={email}
                onChange={(event) => setEmail(event.target.value)}
              />
            </label>

            <label>
              <span>Address <b>*</b></span>
              <textarea
                rows={3}
                required
                maxLength={500}
                placeholder="Address"
                value={address}
                onChange={(event) => setAddress(event.target.value)}
              />
            </label>

            <label className="enquiry-full">
              <span>Remarks <b>*</b></span>
              <textarea
                rows={3}
                required
                maxLength={1000}
                placeholder="Remarks"
                value={remarks}
                onChange={(event) => setRemarks(event.target.value)}
              />
            </label>
          </div>

          <div className="enquiry-actions">
            <button type="submit" className="enquiry-submit" disabled={saving || courses.length === 0}>
              {saving ? 'Saving…' : 'Add Now'}
            </button>
          </div>
        </form>
      )}
    </section>
  )
}

function ViewEnquiryPage({ token, permissions = [] }) {
  const [search, setSearch] = useState('')
  const [page, setPage] = useState(1)
  const [pageSize, setPageSize] = useState(10)
  const [result, setResult] = useState({ items: [], totalCount: 0, page: 1, pageSize: 10, totalPages: 1 })
  const [courses, setCourses] = useState([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [success, setSuccess] = useState('')
  const [exporting, setExporting] = useState('')

  const [editingRow, setEditingRow] = useState(null)
  const [savingEdit, setSavingEdit] = useState(false)

  const canEdit = permissions.includes('Edit')
  const canDelete = permissions.includes('Delete')

  const request = useCallback((path, options = {}) => requestJson(token, path, options), [token])

  useEffect(() => {
    let active = true
    const params = new URLSearchParams({ page: String(page), pageSize: String(pageSize) })
    if (search.trim()) params.set('search', search.trim())
    Promise.all([
      request(`/api/v1/enquiries/paged?${params.toString()}`),
      request('/api/v1/enquiries/courses'),
    ])
      .then(([pagedData, courseRows]) => {
        if (!active) return
        setResult(pagedData)
        setCourses(courseRows)
      })
      .catch((requestError) => { if (active) setError(requestError.message) })
      .finally(() => { if (active) setLoading(false) })
    return () => { active = false }
  }, [request, search, page, pageSize])

  async function reloadPaged() {
    const params = new URLSearchParams({ page: String(page), pageSize: String(pageSize) })
    if (search.trim()) params.set('search', search.trim())
    setResult(await request(`/api/v1/enquiries/paged?${params.toString()}`))
  }

  async function saveEdit(event) {
    event.preventDefault()
    if (!editingRow) return
    setSavingEdit(true)
    setError('')
    setSuccess('')
    try {
      await request(`/api/v1/enquiries/${editingRow.enquiryId}`, {
        method: 'PUT',
        body: JSON.stringify({
          courseId: Number(editingRow.courseId),
          studentName: editingRow.studentName,
          mobileNumber: editingRow.mobileNumber,
          alternativeMobileNumber: editingRow.alternativeMobileNumber || null,
          email: editingRow.email,
          address: editingRow.address,
          remarks: editingRow.remarks,
          status: editingRow.status,
        }),
      })
      setSuccess(`Updated enquiry for "${editingRow.studentName}".`)
      setEditingRow(null)
      await reloadPaged()
    } catch (requestError) {
      setError(requestError.message)
    } finally {
      setSavingEdit(false)
    }
  }

  async function deleteEnquiry(row) {
    if (!window.confirm(`Delete enquiry for "${row.studentName}"?`)) return
    setError('')
    setSuccess('')
    try {
      await request(`/api/v1/enquiries/${row.enquiryId}`, { method: 'DELETE' })
      setSuccess(`Deleted enquiry for "${row.studentName}".`)
      await reloadPaged()
    } catch (requestError) {
      setError(requestError.message)
    }
  }

  async function handleExport(format) {
    setExporting(format)
    setError('')
    try {
      const query = search.trim() ? `?search=${encodeURIComponent(search.trim())}` : ''
      const allRows = await request(`/api/v1/enquiries${query}`)
      if (allRows.length === 0) {
        setError('No student enquiries available to export.')
        return
      }
      if (format === 'excel') {
        exportToExcel(
          allRows.map((r) => ({
            'Student Name': r.studentName,
            Course: r.courseName ? `${r.courseName} (${r.courseCode})` : '',
            'Mobile Number': r.mobileNumber || '',
            'Alt Mobile': r.alternativeMobileNumber || '',
            Email: r.email || '',
            Address: r.address || '',
            Remarks: r.remarks || '',
            Status: r.status,
            Branch: r.branchName,
            'Created Date': r.createdAt ? new Date(r.createdAt).toLocaleDateString('en-IN') : '',
          })),
          'Enquiries',
          'student-enquiries.xlsx',
        )
      } else {
        exportToPdf(
          'Gyanodaya Academy — Student Enquiries',
          `Total records: ${allRows.length} • Generated on ${new Date().toLocaleDateString('en-IN')}`,
          ['Student', 'Course', 'Mobile', 'Alt Mobile', 'Email', 'Address', 'Remarks', 'Status', 'Date'],
          allRows.map((r) => [
            r.studentName,
            r.courseName ? `${r.courseName} (${r.courseCode})` : '—',
            r.mobileNumber || '—',
            r.alternativeMobileNumber || '—',
            r.email || '—',
            r.address || '—',
            r.remarks || '—',
            r.status,
            r.createdAt ? new Date(r.createdAt).toLocaleDateString('en-IN') : '—',
          ]),
          'student-enquiries.pdf',
        )
      }
    } catch (requestError) {
      setError(requestError.message)
    } finally {
      setExporting('')
    }
  }

  return (
    <section className="panel enquiry-panel">
      <div className="enquiry-toolbar">
        <div className="enquiry-toolbar-left">
          <div>
            <small>Admissions pipeline</small>
            <h2>View Enquiry</h2>
          </div>
        </div>
        <div className="enquiry-toolbar-right">
          <input
            type="search"
            className="enquiry-search"
            aria-label="Search student enquiries"
            placeholder="Search Name, Mobile, Course..."
            value={search}
            onChange={(event) => { setSearch(event.target.value); setPage(1) }}
          />
          <select
            className="page-size-select"
            aria-label="Rows per page"
            value={pageSize}
            onChange={(event) => { setPageSize(Number(event.target.value)); setPage(1) }}>
            <option value={10}>10 / page</option>
            <option value={25}>25 / page</option>
            <option value={50}>50 / page</option>
          </select>
          <div className="export-actions">
            <button type="button" className="export-btn excel" disabled={Boolean(exporting)} onClick={() => handleExport('excel')}>
              {exporting === 'excel' ? 'Exporting…' : 'Export Excel'}
            </button>
            <button type="button" className="export-btn pdf" disabled={Boolean(exporting)} onClick={() => handleExport('pdf')}>
              {exporting === 'pdf' ? 'Exporting…' : 'Export PDF'}
            </button>
          </div>
          <span className="role-count">{result.totalCount} enquiries</span>
        </div>
      </div>

      {error && <div className="login-error" role="alert">{error}</div>}
      {success && <div className="registration-success" role="status">{success}</div>}

      {loading ? <p className="role-state">Loading enquiries…</p> : result.items.length === 0 ? (
        <p className="role-state">No student enquiries found.</p>
      ) : (
        <>
          <div className="table-responsive">
            <table className="table role-table align-middle">
              <thead>
                <tr>
                  <th>Student</th>
                  <th>Course</th>
                  <th>Mobile</th>
                  <th>Address</th>
                  <th>Remarks</th>
                  <th>Status</th>
                  <th>Date</th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody>
                {result.items.map((row) => (
                  <tr key={row.enquiryId}>
                    <td>
                      <strong>{row.studentName}</strong>
                      <small>{row.email || '—'}</small>
                    </td>
                    <td>{row.courseName ? `${row.courseName} (${row.courseCode})` : '—'}</td>
                    <td>
                      {row.mobileNumber || '—'}
                      {row.alternativeMobileNumber && <small>Alt: {row.alternativeMobileNumber}</small>}
                    </td>
                    <td>{row.address || '—'}</td>
                    <td>{row.remarks || '—'}</td>
                    <td>
                      <span className={`status ${row.status === 'Enquiry' || row.status === 'Follow Up' || row.status === 'Pending' ? 'pending' : ''}`}>
                        {row.status}
                      </span>
                    </td>
                    <td>{row.createdAt ? new Date(row.createdAt).toLocaleDateString('en-IN') : '—'}</td>
                    <td className="role-actions">
                      {canEdit && <button type="button" onClick={() => setEditingRow({ ...row, courseId: row.courseId ? String(row.courseId) : '' })}>Edit</button>}
                      {canDelete && <button type="button" className="delete-role" onClick={() => deleteEnquiry(row)}>Delete</button>}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>

          <PaginationBar
            page={result.page}
            pageSize={result.pageSize}
            totalCount={result.totalCount}
            totalPages={result.totalPages}
            onPageChange={setPage}
            label="Enquiry pagination"
          />
        </>
      )}

      {editingRow && (
        <div className="admission-modal-backdrop" role="dialog" aria-modal="true" aria-label="Edit Student Enquiry">
          <div className="admission-modal-shell enquiry-edit-shell">
            <div className="admission-modal-actions">
              <strong>Edit Enquiry — {editingRow.studentName}</strong>
              <div>
                <button type="button" onClick={() => setEditingRow(null)}>Close</button>
              </div>
            </div>
            <form className="enquiry-form enquiry-modal-form" onSubmit={saveEdit}>
              <div className="enquiry-grid">
                <label className="enquiry-full">
                  <span>Name <b>*</b></span>
                  <input required maxLength={150} value={editingRow.studentName}
                    onChange={(e) => setEditingRow((prev) => ({ ...prev, studentName: e.target.value }))} />
                </label>
                <label>
                  <span>Course <b>*</b></span>
                  <select required value={editingRow.courseId}
                    onChange={(e) => setEditingRow((prev) => ({ ...prev, courseId: e.target.value }))}>
                    {courses.map((c) => <option key={c.courseId} value={c.courseId}>{c.courseName} - {c.courseCode}</option>)}
                  </select>
                </label>
                <label>
                  <span>Status <b>*</b></span>
                  <select value={editingRow.status}
                    onChange={(e) => setEditingRow((prev) => ({ ...prev, status: e.target.value }))}>
                    <option value="Enquiry">Enquiry</option>
                    <option value="Follow Up">Follow Up</option>
                    <option value="Pending">Pending</option>
                    <option value="Converted">Converted</option>
                    <option value="Closed">Closed</option>
                  </select>
                </label>
                <label>
                  <span>Mobile Number <b>*</b></span>
                  <input type="tel" required pattern="\+?[0-9]{10,15}" value={editingRow.mobileNumber || ''}
                    onChange={(e) => setEditingRow((prev) => ({ ...prev, mobileNumber: e.target.value }))} />
                </label>
                <label>
                  <span>Alternative Mobile Number</span>
                  <input type="tel" pattern="\+?[0-9]{10,15}" value={editingRow.alternativeMobileNumber || ''}
                    onChange={(e) => setEditingRow((prev) => ({ ...prev, alternativeMobileNumber: e.target.value }))} />
                </label>
                <label>
                  <span>Email <b>*</b></span>
                  <input type="email" required maxLength={255} value={editingRow.email || ''}
                    onChange={(e) => setEditingRow((prev) => ({ ...prev, email: e.target.value }))} />
                </label>
                <label>
                  <span>Address <b>*</b></span>
                  <textarea rows={2} required maxLength={500} value={editingRow.address || ''}
                    onChange={(e) => setEditingRow((prev) => ({ ...prev, address: e.target.value }))} />
                </label>
                <label className="enquiry-full">
                  <span>Remarks <b>*</b></span>
                  <textarea rows={2} required maxLength={1000} value={editingRow.remarks || ''}
                    onChange={(e) => setEditingRow((prev) => ({ ...prev, remarks: e.target.value }))} />
                </label>
              </div>
              <div className="enquiry-actions">
                <button type="submit" className="enquiry-submit" disabled={savingEdit}>
                  {savingEdit ? 'Saving…' : 'Save Changes'}
                </button>
                <button type="button" className="enquiry-cancel" onClick={() => setEditingRow(null)}>Cancel</button>
              </div>
            </form>
          </div>
        </div>
      )}
    </section>
  )
}

function StudentRegistration({ token, user }) {
  const { data: options, error: optionsError, loading: optionsLoading } =
    useApiData(token, '/api/v1/masters/registration-options')

  const [branchId, setBranchId] = useState('')
  const [courseId, setCourseId] = useState('')
  const [batchId, setBatchId] = useState('')
  const [batches, setBatches] = useState([])
  const [batchError, setBatchError] = useState('')
  const [fees, setFees] = useState('')
  const [admissionAmount, setAdmissionAmount] = useState('0')
  const [country, setCountry] = useState('')
  const [stateName, setStateName] = useState('')
  const [districtName, setDistrictName] = useState('')
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState('')
  const [success, setSuccess] = useState('')

  const isSuperAdmin = user?.roles?.includes('Super Admin') ?? false
  const defaultBranchId = user?.branchId
    ? String(user.branchId)
    : (options?.branches?.[0]?.branchId ? String(options.branches[0].branchId) : '')
  const effectiveBranchId = branchId || defaultBranchId

  const defaultCountryName =
    options?.countries?.find((c) => c.isDefault)?.countryName ||
    options?.countries?.[0]?.countryName ||
    'India'
  const effectiveCountry = country || defaultCountryName

  const filteredCourses = (options?.courses || []).filter(
    (c) => !effectiveBranchId || c.branchId == null || String(c.branchId) === String(effectiveBranchId))
  const selectedCourseObj = filteredCourses.find((c) => String(c.courseId) === String(courseId))
  const courseDurationMonths = Number(selectedCourseObj?.durationMonths || 0)
  const numericFees = Number(fees || 0)
  const numericAdmissionAmount = Number(admissionAmount || 0)
  const monthlyInstallment = courseDurationMonths > 0 && numericFees >= numericAdmissionAmount
    ? (numericFees - numericAdmissionAmount) / courseDurationMonths
    : 0
  const filteredRegisterUnders = (options?.registerUnders || []).filter(
    (r) => !effectiveBranchId || r.branchId == null || String(r.branchId) === String(effectiveBranchId))
  const selectedCountryObj = (options?.countries || []).find((c) => c.countryName === effectiveCountry)
  const filteredStates = (options?.states || []).filter(
    (s) => !selectedCountryObj || s.countryId === selectedCountryObj.countryId)
  const selectedStateObj = filteredStates.find((s) => s.stateName === stateName)
  const filteredDistricts = (options?.districts || []).filter(
    (d) => selectedStateObj && d.stateId === selectedStateObj.stateId)

  useEffect(() => {
    if (!courseId) return
    let active = true
    getApiData(token, `/api/v1/courses/${courseId}/batches`)
      .then((result) => { if (active) setBatches(result) })
      .catch((requestError) => { if (active) setBatchError(requestError.message) })
    return () => { active = false }
  }, [courseId, token])

  function handleBranchChange(nextBranchId) {
    setBranchId(nextBranchId)
    setCourseId('')
    setBatchId('')
    setBatches([])
  }

  function handleCourseChange(nextCourseId) {
    setCourseId(nextCourseId)
    setBatchId('')
    setBatches([])
    setBatchError('')
    const selected = filteredCourses.find((c) => String(c.courseId) === String(nextCourseId))
    if (selected?.defaultFee != null) {
      setFees(String(selected.defaultFee))
    }
  }

  function handleCountryChange(nextCountry) {
    setCountry(nextCountry)
    setStateName('')
    setDistrictName('')
  }

  function handleStateChange(nextState) {
    setStateName(nextState)
    setDistrictName('')
  }

  async function submitRegistration(event) {
    event.preventDefault()
    const formElement = event.currentTarget
    if (numericAdmissionAmount < 0) {
      setError('Admission amount cannot be negative.')
      return
    }
    if (numericAdmissionAmount > numericFees) {
      setError('Admission amount cannot exceed total course fee.')
      return
    }
    setBusy(true)
    setError('')
    setSuccess('')
    try {
      const body = new FormData(formElement)
      if (!String(body.get('AdmissionAmount') ?? '').trim()) {
        body.set('AdmissionAmount', '0')
      }
      const result = await requestJson(token, '/api/v1/registrations', {
        method: 'POST',
        body,
      })
      setSuccess(
        result.registrationNumber
          ? `Student registered successfully. Redg No.: ${result.registrationNumber} (Admission No.: ${result.admissionNumber})`
          : `Student registered successfully. Admission No.: ${result.admissionNumber}`,
      )
      formElement.reset()
      setCourseId('')
      setBatchId('')
      setBatches([])
      setFees('')
      setAdmissionAmount('0')
      setCountry('')
      setStateName('')
      setDistrictName('')
    } catch (requestError) {
      setError(requestError.message || 'Could not reach the registration service.')
    } finally {
      setBusy(false)
    }
  }

  return (
    <section className="panel registration-panel">
      <div className="panel-header">
        <div><small>Student enrollment</small><h2>New Registration</h2></div>
        <span className="coming-soon">Manual Redg No. separate from primary ID</span>
      </div>
      {optionsError && <div className="login-error" role="alert">{optionsError}</div>}
      {!optionsLoading && filteredCourses.length === 0 &&
        <div className="registration-info">There are no active courses for the selected branch yet. Add one in Master Data before registering a student.</div>}
      {error && <div className="login-error" role="alert">{error}</div>}
      {success && <div className="registration-success" role="status">{success}</div>}

      <form className="registration-form" onSubmit={submitRegistration}>
        <div className="registration-grid">
          <label>Branch <b>*</b>
            <select name="BranchId" required value={effectiveBranchId}
              disabled={!isSuperAdmin && Boolean(user?.branchId)}
              onChange={(event) => handleBranchChange(event.target.value)}>
              <option value="">Select branch</option>
              {(options?.branches || []).map((branch) => (
                <option key={branch.branchId} value={branch.branchId}>{branch.branchName} ({branch.branchCode})</option>
              ))}
            </select>
          </label>
          <label>Title <b>*</b><select name="Title" required defaultValue=""><option value="" disabled>Select</option><option>Mr.</option><option>Ms.</option><option>Mrs.</option><option>Master</option><option>Miss</option></select></label>
          <label>Applicant Name <b>*</b><input name="ApplicantName" required maxLength="150" placeholder="Full name" /></label>
          <label>Relationship <b>*</b><select name="Relationship" required defaultValue=""><option value="" disabled>Select</option><option>Father</option><option>Mother</option><option>Guardian</option></select></label>
          <label>Father Name <b>*</b><input name="FatherName" required maxLength="150" placeholder="Father name" /></label>
          <label>Mother Name <b>*</b><input name="MotherName" required maxLength="150" placeholder="Mother name" /></label>
          <label>Gender <b>*</b>
            <select name="Gender" required defaultValue="">
              <option value="" disabled>{optionsLoading ? 'Loading…' : 'Select gender'}</option>
              {(options?.genders || []).map((g) => <option key={g.genderId} value={g.genderName}>{g.genderName}</option>)}
            </select>
          </label>
          <label>Date of Birth <b>*</b><input name="DateOfBirth" type="date" required max={dateInputToday} /></label>
          <label>Photo <small>(JPEG/PNG, max 2.5 MB)</small><input name="Photo" type="file" accept="image/jpeg,image/png" /></label>
          <label>Signature <small>(JPEG/PNG, max 2.5 MB)</small><input name="Signature" type="file" accept="image/jpeg,image/png" /></label>
          <label>Password <small>(optional)</small><input name="Password" type="password" minLength="8" autoComplete="new-password" placeholder="Optional (min 8 chars)" /></label>
          <label>Redg No. <small>(optional)</small><input name="RegistrationNumber" maxLength="50" placeholder="Optional manual registration no." /></label>
          <label>Registered Under <b>*</b>
            <select name="RegisteredUnder" required defaultValue="">
              <option value="" disabled>{optionsLoading ? 'Loading…' : 'Select staff / source'}</option>
              {filteredRegisterUnders.map((ru) => (
                <option key={ru.registerUnderId} value={ru.displayName}>
                  {ru.displayName}{ru.designation ? ` (${ru.designation})` : ''}
                </option>
              ))}
            </select>
          </label>
          <label>Select Course <b>*</b>
            <select name="CourseId" required value={courseId} onChange={(event) => handleCourseChange(event.target.value)} disabled={optionsLoading || filteredCourses.length === 0}>
              <option value="">{optionsLoading ? 'Loading courses…' : 'Select course'}</option>
              {filteredCourses.map((course) => (
                <option key={course.courseId} value={course.courseId}>
                  {course.courseName} ({course.courseCode})
                </option>
              ))}
            </select>
          </label>
          <label>Select Batch <small>(optional)</small>
            <select name="BatchId" value={batchId} onChange={(event) => setBatchId(event.target.value)} disabled={!courseId || batches.length === 0}>
              <option value="">{!courseId ? 'Select course first' : batches.length === 0 ? 'No batches (optional)' : 'Select batch'}</option>
              {batches.map((batch) => <option key={batch.batchId} value={batch.batchId}>{batch.batchName}</option>)}
            </select>{batchError && <small className="field-error">{batchError}</small>}
          </label>
          <label>Fees <b>*</b><input name="Fees" type="number" min="0" step="0.01" required placeholder="Fees" value={fees} onChange={(event) => setFees(event.target.value)} /></label>
          <label>Admission Amount <small>(₹)</small>
            <input
              name="AdmissionAmount"
              type="number"
              min="0"
              step="0.01"
              max={fees || undefined}
              placeholder="0.00"
              value={admissionAmount}
              onChange={(event) => setAdmissionAmount(event.target.value)}
            />
          </label>
          <label>Monthly Amount <small>{courseDurationMonths > 0 ? `(Fee - Adm.) ÷ ${courseDurationMonths} mo` : '(Select course)'}</small>
            <input
              type="text"
              readOnly
              className="calc-readonly-input"
              value={courseDurationMonths > 0 ? `₹ ${monthlyInstallment.toFixed(2)}` : '—'}
              title="(Course Fee - Admission Amount) / Course Duration"
            />
          </label>
          <label>Date of Admission <b>*</b><input name="DateOfAdmission" type="date" required defaultValue={dateInputToday} /></label>
          <label>Email <b>*</b><input name="Email" type="email" required maxLength="255" placeholder="Enter email" /></label>
          <label>Mobile <b>*</b><input name="Mobile" type="tel" required pattern="\+?[0-9]{10,15}" placeholder="Enter mobile" /></label>
          <label>Mobile Guardian <b>*</b><input name="GuardianPhone" type="tel" required pattern="\+?[0-9]{10,15}" placeholder="Enter guardian mobile" /></label>
          <label>Aadhaar Number <b>*</b><input name="AadhaarNumber" inputMode="numeric" required pattern="[0-9]{12}" maxLength="12" placeholder="12 digit Aadhaar" /></label>
          <label>Learning Mode <b>*</b>
            <select name="LearningMode" required defaultValue="">
              <option value="" disabled>{optionsLoading ? 'Loading…' : 'Select mode'}</option>
              {(options?.learningModes || []).map((m) => <option key={m.learningModeId} value={m.modeName}>{m.modeName}</option>)}
            </select>
          </label>
          <label>Higher Education <b>*</b><select name="HigherEducation" required defaultValue=""><option value="" disabled>Select education</option><option>Below 10th</option><option>10th</option><option>12th</option><option>Graduate</option><option>Postgraduate</option><option>Other</option></select></label>
          <label className="document-field">Student Qualification Documents <b>*</b><small>(PDF/JPEG/PNG, max 5 MB)</small><input name="QualificationDocuments" type="file" required accept="application/pdf,image/jpeg,image/png" /></label>
          <label>Category <b>*</b>
            <select name="Category" required defaultValue="">
              <option value="" disabled>{optionsLoading ? 'Loading…' : 'Select category'}</option>
              {(options?.categories || []).map((c) => <option key={c.categoryId} value={c.categoryName}>{c.categoryName}</option>)}
            </select>
          </label>
          <label className="address-field">Address <b>*</b><input name="Address" required maxLength="500" placeholder="Enter full address" /></label>
          <label>Country <b>*</b>
            <select name="Country" required value={effectiveCountry} onChange={(event) => handleCountryChange(event.target.value)}>
              {(options?.countries || []).map((c) => (
                <option key={c.countryId} value={c.countryName}>{c.countryName}{c.isDefault ? ' (Default)' : ''}</option>
              ))}
            </select>
          </label>
          <label>State <b>*</b>
            <select name="State" required value={stateName} onChange={(event) => handleStateChange(event.target.value)} disabled={filteredStates.length === 0}>
              <option value="" disabled>{filteredStates.length === 0 ? 'No states for country' : 'Select state'}</option>
              {filteredStates.map((s) => <option key={s.stateId} value={s.stateName}>{s.stateName}</option>)}
            </select>
          </label>
          <label>District <b>*</b>
            <select name="District" required value={districtName} onChange={(event) => setDistrictName(event.target.value)} disabled={!stateName || filteredDistricts.length === 0}>
              <option value="" disabled>{!stateName ? 'Select state first' : filteredDistricts.length === 0 ? 'No districts for state' : 'Select district'}</option>
              {filteredDistricts.map((d) => <option key={d.districtId} value={d.districtName}>{d.districtName}</option>)}
            </select>
          </label>
          <label>Pin Code <b>*</b><input name="PinCode" required pattern="[0-9]{6}" maxLength="6" inputMode="numeric" placeholder="Pin code" /></label>
          <label>Sheet No.<input name="SheetNo" maxLength="50" placeholder="Sheet number" /></label>
        </div>
        <button className="role-primary registration-submit" type="submit" disabled={busy || optionsLoading || filteredCourses.length === 0}>
          {busy ? 'Submitting…' : 'Submit Registration'}
        </button>
      </form>
    </section>
  )
}

const masterTabs = [
  { key: 'gender', label: 'Gender' },
  { key: 'course', label: 'Course' },
  { key: 'register-under', label: 'Register Under' },
  { key: 'branch', label: 'Branch' },
  { key: 'category', label: 'Category' },
  { key: 'learning-mode', label: 'Learning Mode' },
  { key: 'country', label: 'Country' },
  { key: 'state', label: 'State' },
  { key: 'district', label: 'District' },
  { key: 'announcement', label: 'Offers / Notifications' },
]

function MasterDataPage({ token, user, permissions = [] }) {
  const [activeTab, setActiveTab] = useState('gender')
  const [masters, setMasters] = useState({
    genders: [], courses: [], registerUnders: [], branches: [],
    categories: [], learningModes: [], countries: [], states: [], districts: [],
  })
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [success, setSuccess] = useState('')
  const [editingId, setEditingId] = useState(null)

  const [offersText, setOffersText] = useState('')
  const [notificationsText, setNotificationsText] = useState('')
  const [defaultTickerMode, setDefaultTickerMode] = useState('Offers')
  const [tickerEnabled, setTickerEnabled] = useState(true)
  const [savingAnnouncement, setSavingAnnouncement] = useState(false)

  // Shared / entity form fields
  const [name, setName] = useState('')
  const [code, setCode] = useState('')
  const [secondary, setSecondary] = useState('')
  const [branchId, setBranchId] = useState('')
  const [countryId, setCountryId] = useState('')
  const [stateId, setStateId] = useState('')
  const [sortOrder, setSortOrder] = useState('1')
  const [durationMonths, setDurationMonths] = useState('')
  const [defaultFee, setDefaultFee] = useState('')
  const [city, setCity] = useState('')
  const [phone, setPhone] = useState('')
  const [email, setEmail] = useState('')
  const [isDefault, setIsDefault] = useState(false)
  const [isActive, setIsActive] = useState(true)
  const [saving, setSaving] = useState(false)

  const isAdminOrSuper = user?.roles?.some((r) => r === 'Super Admin' || r === 'Admin') ?? false
  const visibleMasterTabs = isAdminOrSuper ? masterTabs : masterTabs.filter((t) => t.key !== 'announcement')
  const canAdd = permissions.includes('Add')
  const canEdit = permissions.includes('Edit')
  const canDelete = permissions.includes('Delete')

  const request = useCallback((path, options = {}) => requestJson(token, path, options), [token])

  const loadMasters = useCallback(async () => {
    const data = await request('/api/v1/masters')
    setMasters(data)
    const india = data.countries?.find((c) => c.isDefault) || data.countries?.[0]
    if (india) setCountryId((prev) => prev || String(india.countryId))
    if (data.states?.length) setStateId((prev) => prev || String(data.states[0].stateId))
  }, [request])

  useEffect(() => {
    let active = true
    Promise.all([
      request('/api/v1/masters'),
      isAdminOrSuper ? request('/api/v1/masters/announcement') : Promise.resolve(null),
    ])
      .then(([data, ann]) => {
        if (!active) return
        setMasters(data)
        const india = data.countries?.find((c) => c.isDefault) || data.countries?.[0]
        if (india) setCountryId((prev) => prev || String(india.countryId))
        if (data.states?.length) setStateId((prev) => prev || String(data.states[0].stateId))
        if (ann) {
          setOffersText(ann.offersText || '')
          setNotificationsText(ann.notificationsText || '')
          setDefaultTickerMode(ann.defaultMode || 'Offers')
          setTickerEnabled(Boolean(ann.isEnabled))
        }
      })
      .catch((requestError) => { if (active) setError(requestError.message) })
      .finally(() => { if (active) setLoading(false) })
    return () => { active = false }
  }, [isAdminOrSuper, request])

  async function saveAnnouncement(event) {
    event.preventDefault()
    setSavingAnnouncement(true)
    setError('')
    setSuccess('')
    try {
      const updated = await request('/api/v1/masters/announcement', {
        method: 'PUT',
        body: JSON.stringify({
          offersText,
          notificationsText,
          defaultMode: defaultTickerMode,
          isEnabled: tickerEnabled,
        }),
      })
      setOffersText(updated.offersText || '')
      setNotificationsText(updated.notificationsText || '')
      setDefaultTickerMode(updated.defaultMode || 'Offers')
      setTickerEnabled(Boolean(updated.isEnabled))
      setSuccess('Main screen Offers / Notifications ticker updated successfully.')
    } catch (requestError) {
      setError(requestError.message)
    } finally {
      setSavingAnnouncement(false)
    }
  }

  function resetForm(nextTab) {
    setEditingId(null)
    setName('')
    setCode('')
    setSecondary('')
    setBranchId('')
    setSortOrder('1')
    setDurationMonths('')
    setDefaultFee('')
    setCity('')
    setPhone('')
    setEmail('')
    setIsDefault(false)
    setIsActive(true)
    if (nextTab) {
      setActiveTab(nextTab)
      setError('')
      setSuccess('')
    }
  }

  function startEdit(row) {
    setError('')
    setSuccess('')
    setIsActive(row.isActive)
    if (activeTab === 'gender') {
      setEditingId(row.genderId); setName(row.genderName); setSortOrder(String(row.sortOrder))
    } else if (activeTab === 'category') {
      setEditingId(row.categoryId); setName(row.categoryName); setSortOrder(String(row.sortOrder))
    } else if (activeTab === 'learning-mode') {
      setEditingId(row.learningModeId); setName(row.modeName); setSortOrder(String(row.sortOrder))
    } else if (activeTab === 'register-under') {
      setEditingId(row.registerUnderId); setName(row.displayName); setSecondary(row.designation || ''); setBranchId(row.branchId ? String(row.branchId) : '')
    } else if (activeTab === 'course') {
      setEditingId(row.courseId); setName(row.courseName); setCode(row.courseCode); setBranchId(row.branchId ? String(row.branchId) : ''); setDurationMonths(row.durationMonths != null ? String(row.durationMonths) : ''); setDefaultFee(row.defaultFee != null ? String(row.defaultFee) : '')
    } else if (activeTab === 'branch') {
      setEditingId(row.branchId); setName(row.branchName); setCode(row.branchCode); setSecondary(row.address || ''); setCity(row.city || ''); setPhone(row.phone || ''); setEmail(row.email || '')
    } else if (activeTab === 'country') {
      setEditingId(row.countryId); setName(row.countryName); setCode(row.countryCode || ''); setIsDefault(Boolean(row.isDefault))
    } else if (activeTab === 'state') {
      setEditingId(row.stateId); setCountryId(String(row.countryId)); setName(row.stateName); setCode(row.stateCode || '')
    } else if (activeTab === 'district') {
      setEditingId(row.districtId); setStateId(String(row.stateId)); setName(row.districtName)
    }
  }

  async function saveMaster(event) {
    event.preventDefault()
    setSaving(true)
    setError('')
    setSuccess('')
    try {
      let endpoint = ''
      let body = {}
      if (activeTab === 'gender') {
        endpoint = 'genders'
        body = { name, sortOrder: Number(sortOrder) || 0, isActive }
      } else if (activeTab === 'category') {
        endpoint = 'categories'
        body = { name, sortOrder: Number(sortOrder) || 0, isActive }
      } else if (activeTab === 'learning-mode') {
        endpoint = 'learning-modes'
        body = { name, sortOrder: Number(sortOrder) || 0, isActive }
      } else if (activeTab === 'register-under') {
        endpoint = 'register-under'
        body = { displayName: name, designation: secondary || null, branchId: branchId ? Number(branchId) : null, isActive }
      } else if (activeTab === 'course') {
        endpoint = 'courses'
        body = {
          branchId: branchId ? Number(branchId) : null,
          courseName: name,
          courseCode: code,
          durationMonths: durationMonths ? Number(durationMonths) : null,
          defaultFee: defaultFee ? Number(defaultFee) : null,
          isActive,
        }
      } else if (activeTab === 'branch') {
        endpoint = 'branches'
        body = { branchName: name, branchCode: code, address: secondary || null, city: city || null, phone: phone || null, email: email || null, isActive }
      } else if (activeTab === 'country') {
        endpoint = 'countries'
        body = { countryName: name, countryCode: code || null, isDefault, isActive }
      } else if (activeTab === 'state') {
        endpoint = 'states'
        body = { countryId: Number(countryId), stateName: name, stateCode: code || null, isActive }
      } else if (activeTab === 'district') {
        endpoint = 'districts'
        body = { stateId: Number(stateId), districtName: name, isActive }
      }

      await request(editingId ? `/api/v1/masters/${endpoint}/${editingId}` : `/api/v1/masters/${endpoint}`, {
        method: editingId ? 'PUT' : 'POST',
        body: JSON.stringify(body),
      })
      const currentLabel = masterTabs.find((t) => t.key === activeTab)?.label || 'Master'
      setSuccess(`${currentLabel} record ${editingId ? 'updated' : 'added'}.`)
      resetForm()
      await loadMasters()
    } catch (requestError) {
      setError(requestError.message)
    } finally {
      setSaving(false)
    }
  }

  async function deleteMaster(id, label) {
    if (!window.confirm(`Delete "${label}"?`)) return
    setError('')
    setSuccess('')
    try {
      await request(`/api/v1/masters/${activeTab}/${id}`, { method: 'DELETE' })
      setSuccess(`Deleted "${label}".`)
      if (editingId === id) resetForm()
      await loadMasters()
    } catch (requestError) {
      setError(requestError.message)
    }
  }

  const activeRowsCount = (() => {
    if (activeTab === 'announcement') return 1
    if (activeTab === 'gender') return masters.genders.length
    if (activeTab === 'course') return masters.courses.length
    if (activeTab === 'register-under') return masters.registerUnders.length
    if (activeTab === 'branch') return masters.branches.length
    if (activeTab === 'category') return masters.categories.length
    if (activeTab === 'learning-mode') return masters.learningModes.length
    if (activeTab === 'country') return masters.countries.length
    if (activeTab === 'state') return masters.states.length
    return masters.districts.length
  })()

  return (
    <section className="panel role-management master-page">
      <div className="panel-header">
        <div>
          <small>Master configuration</small>
          <h2>Master Data</h2>
        </div>
        <span className="role-count">{activeRowsCount} records</span>
      </div>

      <div className="rbac-tabs master-tabs" role="tablist" aria-label="Master data categories">
        {visibleMasterTabs.map((tab) => (
          <button key={tab.key} type="button" role="tab" aria-selected={activeTab === tab.key}
            className={activeTab === tab.key ? 'active' : ''}
            onClick={() => resetForm(tab.key)}>
            {tab.label}
          </button>
        ))}
      </div>

      {error && <div className="login-error" role="alert">{error}</div>}
      {success && <div className="registration-success" role="status">{success}</div>}

      {activeTab === 'announcement' ? (
        <form className="role-form master-form announcement-feed-form" onSubmit={saveAnnouncement}>
          <h3>Main Website Offers &amp; Notifications Feed</h3>
          <p className="role-intro">
            Feed the Offers and Notifications text shown in the left-to-right toggle bar immediately after opening the main website.
          </p>
          <div className="announcement-feed-grid">
            <label className="wide">
              Offers Text (Left Toggle)
              <input
                type="text"
                maxLength={500}
                placeholder="Enter active offers / fee discount / scholarship announcement..."
                value={offersText}
                onChange={(e) => setOffersText(e.target.value)}
              />
            </label>
            <label className="wide">
              Notifications Text (Right Toggle)
              <input
                type="text"
                maxLength={500}
                placeholder="Enter batch dates, exam notice, or general announcement..."
                value={notificationsText}
                onChange={(e) => setNotificationsText(e.target.value)}
              />
            </label>
            <label>
              Default Selected Side
              <select value={defaultTickerMode} onChange={(e) => setDefaultTickerMode(e.target.value)}>
                <option value="Offers">Offers (Left)</option>
                <option value="Notifications">Notifications (Right)</option>
              </select>
            </label>
            <label className="active-role">
              <input type="checkbox" checked={tickerEnabled} onChange={(e) => setTickerEnabled(e.target.checked)} />
              Show Offers / Notifications Toggle on Main Screen
            </label>
          </div>
          <div className="role-form-actions">
            <button type="submit" className="role-primary" disabled={savingAnnouncement || !canEdit}>
              {savingAnnouncement ? 'Saving…' : 'Save & Publish to Main Screen'}
            </button>
          </div>
        </form>
      ) : (
        <>
          {(canAdd || (editingId && canEdit)) && (
        <form className="role-form master-form" onSubmit={saveMaster}>
          <h3>{editingId ? 'Update' : 'Add'} {masterTabs.find((t) => t.key === activeTab)?.label}</h3>
          <div className="master-form-grid">
            {(activeTab === 'gender' || activeTab === 'category' || activeTab === 'learning-mode') && (
              <>
                <label>Name<input required maxLength={50} value={name} onChange={(e) => setName(e.target.value)} /></label>
                <label>Sort Order<input type="number" min="0" value={sortOrder} onChange={(e) => setSortOrder(e.target.value)} /></label>
              </>
            )}

            {activeTab === 'register-under' && (
              <>
                <label>Staff / Source Name<input required maxLength={150} value={name} onChange={(e) => setName(e.target.value)} /></label>
                <label>Designation<input maxLength={100} value={secondary} onChange={(e) => setSecondary(e.target.value)} placeholder="e.g. Counselor" /></label>
                <label>Branch
                  <select value={branchId} onChange={(e) => setBranchId(e.target.value)}>
                    <option value="">All Branches</option>
                    {masters.branches.map((b) => <option key={b.branchId} value={b.branchId}>{b.branchName}</option>)}
                  </select>
                </label>
              </>
            )}

            {activeTab === 'course' && (
              <>
                <label>Course Name<input required maxLength={150} value={name} onChange={(e) => setName(e.target.value)} /></label>
                <label>Course Code<input required maxLength={30} value={code} onChange={(e) => setCode(e.target.value)} placeholder="e.g. DCA" /></label>
                <label>Branch
                  <select value={branchId} onChange={(e) => setBranchId(e.target.value)}>
                    <option value="">All Branches</option>
                    {masters.branches.map((b) => <option key={b.branchId} value={b.branchId}>{b.branchName}</option>)}
                  </select>
                </label>
                <label>Duration (Months)<input type="number" min="1" value={durationMonths} onChange={(e) => setDurationMonths(e.target.value)} /></label>
                <label>Default Fee (₹)<input type="number" min="0" step="0.01" value={defaultFee} onChange={(e) => setDefaultFee(e.target.value)} /></label>
              </>
            )}

            {activeTab === 'branch' && (
              <>
                <label>Branch Name<input required maxLength={150} value={name} onChange={(e) => setName(e.target.value)} /></label>
                <label>Branch Code<input required maxLength={30} value={code} onChange={(e) => setCode(e.target.value)} placeholder="e.g. BR-002" /></label>
                <label>City<input maxLength={100} value={city} onChange={(e) => setCity(e.target.value)} /></label>
                <label>Phone<input maxLength={30} value={phone} onChange={(e) => setPhone(e.target.value)} /></label>
                <label>Email<input type="email" maxLength={255} value={email} onChange={(e) => setEmail(e.target.value)} /></label>
                <label>Address<input maxLength={500} value={secondary} onChange={(e) => setSecondary(e.target.value)} /></label>
              </>
            )}

            {activeTab === 'country' && (
              <>
                <label>Country Name<input required maxLength={100} value={name} onChange={(e) => setName(e.target.value)} /></label>
                <label>Country Code<input maxLength={10} value={code} onChange={(e) => setCode(e.target.value)} placeholder="e.g. IN" /></label>
                <label className="active-role"><input type="checkbox" checked={isDefault} onChange={(e) => setIsDefault(e.target.checked)} /> Default Country</label>
              </>
            )}

            {activeTab === 'state' && (
              <>
                <label>Country
                  <select required value={countryId} onChange={(e) => setCountryId(e.target.value)}>
                    {masters.countries.map((c) => <option key={c.countryId} value={c.countryId}>{c.countryName}</option>)}
                  </select>
                </label>
                <label>State Name<input required maxLength={100} value={name} onChange={(e) => setName(e.target.value)} /></label>
                <label>State Code<input maxLength={15} value={code} onChange={(e) => setCode(e.target.value)} placeholder="e.g. MH" /></label>
              </>
            )}

            {activeTab === 'district' && (
              <>
                <label>State
                  <select required value={stateId} onChange={(e) => setStateId(e.target.value)}>
                    {masters.states.map((s) => <option key={s.stateId} value={s.stateId}>{s.stateName} ({s.countryName})</option>)}
                  </select>
                </label>
                <label>District Name<input required maxLength={100} value={name} onChange={(e) => setName(e.target.value)} /></label>
              </>
            )}

            <label className="active-role"><input type="checkbox" checked={isActive} onChange={(e) => setIsActive(e.target.checked)} /> Active</label>
            <div className="role-form-actions">
              <button type="submit" className="role-primary" disabled={saving || (editingId ? !canEdit : !canAdd)}>
                {saving ? 'Saving…' : editingId ? 'Save changes' : 'Add record'}
              </button>
              {editingId && <button type="button" onClick={() => resetForm()}>Cancel</button>}
            </div>
          </div>
        </form>
      )}

      {loading ? <p className="role-state">Loading master data…</p> : (
        <div className="table-responsive">
          <table className="table role-table align-middle">
            <thead>
              <tr>
                {activeTab === 'gender' && <><th>Gender</th><th>Sort Order</th><th>Status</th><th>Actions</th></>}
                {activeTab === 'category' && <><th>Category</th><th>Sort Order</th><th>Status</th><th>Actions</th></>}
                {activeTab === 'learning-mode' && <><th>Learning Mode</th><th>Sort Order</th><th>Status</th><th>Actions</th></>}
                {activeTab === 'register-under' && <><th>Name</th><th>Designation</th><th>Branch</th><th>Status</th><th>Actions</th></>}
                {activeTab === 'course' && <><th>Course</th><th>Code</th><th>Branch</th><th>Duration</th><th>Default Fee</th><th>Status</th><th>Actions</th></>}
                {activeTab === 'branch' && <><th>Branch</th><th>Code</th><th>City</th><th>Contact</th><th>Status</th><th>Actions</th></>}
                {activeTab === 'country' && <><th>Country</th><th>Code</th><th>Default</th><th>Status</th><th>Actions</th></>}
                {activeTab === 'state' && <><th>State</th><th>Code</th><th>Country</th><th>Status</th><th>Actions</th></>}
                {activeTab === 'district' && <><th>District</th><th>State</th><th>Status</th><th>Actions</th></>}
              </tr>
            </thead>
            <tbody>
              {activeTab === 'gender' && masters.genders.map((r) => (
                <tr key={r.genderId}>
                  <td><strong>{r.genderName}</strong></td><td>{r.sortOrder}</td>
                  <td><span className={`status ${r.isActive ? '' : 'pending'}`}>{r.isActive ? 'Active' : 'Inactive'}</span></td>
                  <td className="role-actions">
                    {canEdit && <button type="button" onClick={() => startEdit(r)}>Edit</button>}
                    {canDelete && <button type="button" className="delete-role" onClick={() => deleteMaster(r.genderId, r.genderName)}>Delete</button>}
                  </td>
                </tr>
              ))}
              {activeTab === 'category' && masters.categories.map((r) => (
                <tr key={r.categoryId}>
                  <td><strong>{r.categoryName}</strong></td><td>{r.sortOrder}</td>
                  <td><span className={`status ${r.isActive ? '' : 'pending'}`}>{r.isActive ? 'Active' : 'Inactive'}</span></td>
                  <td className="role-actions">
                    {canEdit && <button type="button" onClick={() => startEdit(r)}>Edit</button>}
                    {canDelete && <button type="button" className="delete-role" onClick={() => deleteMaster(r.categoryId, r.categoryName)}>Delete</button>}
                  </td>
                </tr>
              ))}
              {activeTab === 'learning-mode' && masters.learningModes.map((r) => (
                <tr key={r.learningModeId}>
                  <td><strong>{r.modeName}</strong></td><td>{r.sortOrder}</td>
                  <td><span className={`status ${r.isActive ? '' : 'pending'}`}>{r.isActive ? 'Active' : 'Inactive'}</span></td>
                  <td className="role-actions">
                    {canEdit && <button type="button" onClick={() => startEdit(r)}>Edit</button>}
                    {canDelete && <button type="button" className="delete-role" onClick={() => deleteMaster(r.learningModeId, r.modeName)}>Delete</button>}
                  </td>
                </tr>
              ))}
              {activeTab === 'register-under' && masters.registerUnders.map((r) => (
                <tr key={r.registerUnderId}>
                  <td><strong>{r.displayName}</strong></td><td>{r.designation || '—'}</td><td>{r.branchName || 'All Branches'}</td>
                  <td><span className={`status ${r.isActive ? '' : 'pending'}`}>{r.isActive ? 'Active' : 'Inactive'}</span></td>
                  <td className="role-actions">
                    {canEdit && <button type="button" onClick={() => startEdit(r)}>Edit</button>}
                    {canDelete && <button type="button" className="delete-role" onClick={() => deleteMaster(r.registerUnderId, r.displayName)}>Delete</button>}
                  </td>
                </tr>
              ))}
              {activeTab === 'course' && masters.courses.map((r) => (
                <tr key={r.courseId}>
                  <td><strong>{r.courseName}</strong></td><td>{r.courseCode}</td><td>{r.branchName || 'All Branches'}</td>
                  <td>{r.durationMonths ? `${r.durationMonths} mo` : '—'}</td>
                  <td>{r.defaultFee != null ? `₹${r.defaultFee}` : '—'}</td>
                  <td><span className={`status ${r.isActive ? '' : 'pending'}`}>{r.isActive ? 'Active' : 'Inactive'}</span></td>
                  <td className="role-actions">
                    {canEdit && <button type="button" onClick={() => startEdit(r)}>Edit</button>}
                    {canDelete && <button type="button" className="delete-role" onClick={() => deleteMaster(r.courseId, r.courseName)}>Delete</button>}
                  </td>
                </tr>
              ))}
              {activeTab === 'branch' && masters.branches.map((r) => (
                <tr key={r.branchId}>
                  <td><strong>{r.branchName}</strong><small>{r.address || '—'}</small></td><td>{r.branchCode}</td><td>{r.city || '—'}</td>
                  <td>{r.phone || r.email || '—'}</td>
                  <td><span className={`status ${r.isActive ? '' : 'pending'}`}>{r.isActive ? 'Active' : 'Inactive'}</span></td>
                  <td className="role-actions">
                    {canEdit && <button type="button" onClick={() => startEdit(r)}>Edit</button>}
                    {canDelete && <button type="button" className="delete-role" onClick={() => deleteMaster(r.branchId, r.branchName)}>Delete</button>}
                  </td>
                </tr>
              ))}
              {activeTab === 'country' && masters.countries.map((r) => (
                <tr key={r.countryId}>
                  <td><strong>{r.countryName}</strong></td><td>{r.countryCode || '—'}</td>
                  <td>{r.isDefault ? <span className="status">Default</span> : '—'}</td>
                  <td><span className={`status ${r.isActive ? '' : 'pending'}`}>{r.isActive ? 'Active' : 'Inactive'}</span></td>
                  <td className="role-actions">
                    {canEdit && <button type="button" onClick={() => startEdit(r)}>Edit</button>}
                    {canDelete && !r.isDefault && <button type="button" className="delete-role" onClick={() => deleteMaster(r.countryId, r.countryName)}>Delete</button>}
                  </td>
                </tr>
              ))}
              {activeTab === 'state' && masters.states.map((r) => (
                <tr key={r.stateId}>
                  <td><strong>{r.stateName}</strong></td><td>{r.stateCode || '—'}</td><td>{r.countryName}</td>
                  <td><span className={`status ${r.isActive ? '' : 'pending'}`}>{r.isActive ? 'Active' : 'Inactive'}</span></td>
                  <td className="role-actions">
                    {canEdit && <button type="button" onClick={() => startEdit(r)}>Edit</button>}
                    {canDelete && <button type="button" className="delete-role" onClick={() => deleteMaster(r.stateId, r.stateName)}>Delete</button>}
                  </td>
                </tr>
              ))}
              {activeTab === 'district' && masters.districts.map((r) => (
                <tr key={r.districtId}>
                  <td><strong>{r.districtName}</strong></td><td>{r.stateName}</td>
                  <td><span className={`status ${r.isActive ? '' : 'pending'}`}>{r.isActive ? 'Active' : 'Inactive'}</span></td>
                  <td className="role-actions">
                    {canEdit && <button type="button" onClick={() => startEdit(r)}>Edit</button>}
                    {canDelete && <button type="button" className="delete-role" onClick={() => deleteMaster(r.districtId, r.districtName)}>Delete</button>}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
        </>
      )}
    </section>
  )
}

function RoleManagement({ token, user, permissions = [], onAccessUpdated }) {
  const [activeTab, setActiveTab] = useState('roles')
  const [roles, setRoles] = useState([])
  const [catalog, setCatalog] = useState({ pages: [], permissions: [], branches: [] })
  const [users, setUsers] = useState([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [success, setSuccess] = useState('')

  // Role create/update form
  const [roleName, setRoleName] = useState('')
  const [description, setDescription] = useState('')
  const [active, setActive] = useState(true)
  const [editingId, setEditingId] = useState(null)

  // Selected role & its page permissions matrix
  const [selectedRoleId, setSelectedRoleId] = useState(null)
  const [roleMatrix, setRoleMatrix] = useState([])
  const [roleMatrixLoading, setRoleMatrixLoading] = useState(false)
  const [savingRolePerms, setSavingRolePerms] = useState(false)

  // Selected user, roles, & per-user page access matrix
  const [selectedUserId, setSelectedUserId] = useState(null)
  const [selectedUserRoleIds, setSelectedUserRoleIds] = useState([])
  const [userAccessRows, setUserAccessRows] = useState([])
  const [userAccessLoading, setUserAccessLoading] = useState(false)
  const [savingUserRoles, setSavingUserRoles] = useState(false)
  const [savingUserAccess, setSavingUserAccess] = useState(false)

  // Add user form
  const [showAddUser, setShowAddUser] = useState(false)
  const [newUserFullName, setNewUserFullName] = useState('')
  const [newUserName, setNewUserName] = useState('')
  const [newUserEmail, setNewUserEmail] = useState('')
  const [newUserPassword, setNewUserPassword] = useState('')
  const [newUserBranchId, setNewUserBranchId] = useState('')
  const [newUserRoleIds, setNewUserRoleIds] = useState([])
  const [creatingUser, setCreatingUser] = useState(false)
  const [newFranchiseBranch, setNewFranchiseBranch] = useState(emptyFranchiseBranch)
  const [newFranchisePdf, setNewFranchisePdf] = useState(null)
  const [newFranchisePdfKey, setNewFranchisePdfKey] = useState(0)
  const [docPreview, setDocPreview] = useState(null)

  const isSuperAdmin = user?.roles?.includes('Super Admin') ?? false
  const isNewFranchiseUser = roles.some(
    (r) => newUserRoleIds.includes(r.roleId) && r.roleName.toLowerCase() === 'franchise owner')
  const canManage = isSuperAdmin
  const canAdd = canManage && permissions.includes('Add')
  const canEdit = canManage && permissions.includes('Edit')
  const canDelete = canManage && permissions.includes('Delete')

  const request = useCallback((path, options = {}) => requestJson(token, path, options), [token])

  const loadRolePermissions = useCallback(async (roleId) => {
    if (!roleId) return
    setRoleMatrixLoading(true)
    try {
      const rows = await request(`/api/v1/roles/${roleId}/permissions`)
      setRoleMatrix(rows)
    } catch (requestError) {
      setError(requestError.message)
    } finally {
      setRoleMatrixLoading(false)
    }
  }, [request])

  const loadUserAccess = useCallback(async (userId) => {
    if (!userId) return
    setUserAccessLoading(true)
    try {
      const rows = await request(`/api/v1/roles/users/${userId}/page-access`)
      setUserAccessRows(rows)
    } catch (requestError) {
      setError(requestError.message)
    } finally {
      setUserAccessLoading(false)
    }
  }, [request])

  const loadAllData = useCallback(async () => {
    setError('')
    try {
      const [rolesData, catalogData, usersData] = await Promise.all([
        request('/api/v1/roles'),
        isSuperAdmin ? request('/api/v1/roles/catalog') : Promise.resolve({ pages: [], permissions: [], branches: [] }),
        isSuperAdmin ? request('/api/v1/roles/users') : Promise.resolve([]),
      ])
      setRoles(rolesData)
      setCatalog(catalogData)
      setUsers(usersData)
      if (catalogData?.branches?.length) {
        setNewUserBranchId((prev) => prev || String(catalogData.branches[0].branchId))
      }
      if (rolesData.length > 0 && isSuperAdmin) {
        setSelectedRoleId((prev) => prev || rolesData[0].roleId)
      }
      if (usersData.length > 0 && isSuperAdmin) {
        setSelectedUserId((prev) => prev || usersData[0].userId)
      }
    } catch (requestError) {
      setError(requestError.message)
    } finally {
      setLoading(false)
    }
  }, [isSuperAdmin, request])

  useEffect(() => {
    if (!isSuperAdmin) return
    let active = true
    Promise.all([
      request('/api/v1/roles'),
      request('/api/v1/roles/catalog'),
      request('/api/v1/roles/users'),
    ])
      .then(([rolesData, catalogData, usersData]) => {
        if (!active) return
        setRoles(rolesData)
        setCatalog(catalogData)
        setUsers(usersData)
        if (catalogData?.branches?.length) {
          setNewUserBranchId((prev) => prev || String(catalogData.branches[0].branchId))
        }
        if (rolesData.length > 0 && isSuperAdmin) {
          setSelectedRoleId((prev) => prev || rolesData[0].roleId)
        }
        if (usersData.length > 0 && isSuperAdmin) {
          setSelectedUserId((prev) => {
            const nextId = prev || usersData[0].userId
            const target = usersData.find((u) => u.userId === nextId)
            if (target) setSelectedUserRoleIds(target.roleIds || [])
            return nextId
          })
        }
      })
      .catch((requestError) => { if (active) setError(requestError.message) })
      .finally(() => { if (active) setLoading(false) })
    return () => { active = false }
  }, [isSuperAdmin, request])

  useEffect(() => {
    if (!isSuperAdmin || !selectedRoleId) return
    let active = true
    request(`/api/v1/roles/${selectedRoleId}/permissions`)
      .then((rows) => { if (active) setRoleMatrix(rows) })
      .catch((requestError) => { if (active) setError(requestError.message) })
    return () => { active = false }
  }, [isSuperAdmin, selectedRoleId, request])

  useEffect(() => {
    if (!isSuperAdmin || !selectedUserId) return
    let active = true
    request(`/api/v1/roles/users/${selectedUserId}/page-access`)
      .then((rows) => { if (active) setUserAccessRows(rows) })
      .catch((requestError) => { if (active) setError(requestError.message) })
    return () => { active = false }
  }, [isSuperAdmin, selectedUserId, request])

  function startEdit(role) {
    setEditingId(role.roleId)
    setRoleName(role.roleName)
    setDescription(role.description || '')
    setActive(role.isActive)
    setSelectedRoleId(role.roleId)
  }

  function clearForm() {
    setEditingId(null)
    setRoleName('')
    setDescription('')
    setActive(true)
  }

  async function saveRole(event) {
    event.preventDefault()
    setError('')
    setSuccess('')
    const body = JSON.stringify({ roleName, description, isActive: active })
    try {
      if (editingId) {
        await request(`/api/v1/roles/${editingId}`, { method: 'PUT', body })
        setSuccess(`Role "${roleName.trim()}" updated.`)
      } else {
        const created = await request('/api/v1/roles', { method: 'POST', body })
        setSuccess(`Role "${roleName.trim()}" created. Configure its page access below.`)
        if (created?.roleId) setSelectedRoleId(created.roleId)
      }
      clearForm()
      await loadAllData()
      await onAccessUpdated?.()
    } catch (requestError) {
      setError(requestError.message)
    }
  }

  async function deleteRole(role) {
    if (!window.confirm(`Delete the "${role.roleName}" role?`)) return
    setError('')
    setSuccess('')
    try {
      await request(`/api/v1/roles/${role.roleId}`, { method: 'DELETE' })
      setSuccess(`Role "${role.roleName}" deleted.`)
      if (selectedRoleId === role.roleId) setSelectedRoleId(null)
      await loadAllData()
    } catch (requestError) {
      setError(requestError.message)
    }
  }

  const selectedRole = roles.find((r) => r.roleId === selectedRoleId) || null
  const groupedRolePages = catalog.pages.map((page) => {
    const perms = roleMatrix.filter((row) => row.pageId === page.pageId)
    const viewPerm = perms.find((p) => p.permissionName === 'View')
    return { ...page, perms, pageEnabled: Boolean(viewPerm?.isGranted) }
  })

  function toggleRolePermission(pageId, permissionId) {
    setRoleMatrix((prev) => {
      const target = prev.find((r) => r.pageId === pageId && r.permissionId === permissionId)
      if (!target) return prev
      const nextGranted = !target.isGranted
      const viewRow = prev.find((r) => r.pageId === pageId && r.permissionName === 'View')
      return prev.map((row) => {
        if (row.pageId !== pageId) return row
        if (row.permissionId === permissionId) return { ...row, isGranted: nextGranted }
        if (nextGranted && viewRow && row.permissionId === viewRow.permissionId) {
          return { ...row, isGranted: true }
        }
        if (!nextGranted && target.permissionName === 'View') {
          return { ...row, isGranted: false }
        }
        return row
      })
    })
  }

  function toggleRolePageAccess(pageId, enable) {
    setRoleMatrix((prev) => prev.map((row) => {
      if (row.pageId !== pageId) return row
      if (!enable) return { ...row, isGranted: false }
      if (row.permissionName === 'View') return { ...row, isGranted: true }
      if (row.routePath === '/registration' && row.permissionName === 'Add') return { ...row, isGranted: true }
      return row
    }))
  }

  function setAllRolePages(enable) {
    setRoleMatrix((prev) => prev.map((row) => ({ ...row, isGranted: enable })))
  }

  async function saveRolePermissions() {
    if (!selectedRoleId) return
    setSavingRolePerms(true)
    setError('')
    setSuccess('')
    try {
      const payload = roleMatrix.map((row) => ({
        pageId: row.pageId,
        permissionId: row.permissionId,
        isGranted: row.isGranted,
      }))
      await request(`/api/v1/roles/${selectedRoleId}/permissions`, {
        method: 'PUT',
        body: JSON.stringify(payload),
      })
      setSuccess(`Saved page access permissions for role "${selectedRole?.roleName}".`)
      await loadRolePermissions(selectedRoleId)
      await loadUserAccess(selectedUserId)
      await onAccessUpdated?.()
    } catch (requestError) {
      setError(requestError.message)
    } finally {
      setSavingRolePerms(false)
    }
  }

  const selectedUser = users.find((u) => u.userId === selectedUserId) || null
  const groupedUserPages = catalog.pages.map((page) => {
    const perms = userAccessRows.filter((row) => row.pageId === page.pageId)
    const viewPerm = perms.find((p) => p.permissionName === 'View')
    return {
      ...page,
      perms,
      roleDefault: Boolean(viewPerm?.roleGranted),
      pageAccessMode: viewPerm?.accessMode || 'Inherit',
      effectiveEnabled: Boolean(viewPerm?.effectiveGranted),
    }
  })

  function setUserPermissionMode(pageId, permissionId, nextMode) {
    setUserAccessRows((prev) => prev.map((row) => {
      if (row.pageId !== pageId || row.permissionId !== permissionId) return row
      const effectiveGranted = nextMode === 'Allow' ? true : nextMode === 'Deny' ? false : row.roleGranted
      return { ...row, accessMode: nextMode, effectiveGranted }
    }))
  }

  function setUserPageAccessMode(pageId, nextMode) {
    setUserAccessRows((prev) => prev.map((row) => {
      if (row.pageId !== pageId) return row
      let mode = row.accessMode
      if (nextMode === 'Inherit') {
        mode = 'Inherit'
      } else if (nextMode === 'Deny') {
        mode = 'Deny'
      } else if (nextMode === 'Allow') {
        if (row.permissionName === 'View' || (row.routePath === '/registration' && row.permissionName === 'Add')) {
          mode = 'Allow'
        }
      }
      const effectiveGranted = mode === 'Allow' ? true : mode === 'Deny' ? false : row.roleGranted
      return { ...row, accessMode: mode, effectiveGranted }
    }))
  }

  function setAllUserPagesMode(mode) {
    setUserAccessRows((prev) => prev.map((row) => {
      const effectiveGranted = mode === 'Allow' ? true : mode === 'Deny' ? false : row.roleGranted
      return { ...row, accessMode: mode, effectiveGranted }
    }))
  }

  function toggleSelectedUserRole(roleId) {
    setSelectedUserRoleIds((prev) =>
      prev.includes(roleId) ? prev.filter((id) => id !== roleId) : [...prev, roleId])
  }

  async function saveUserRoles() {
    if (!selectedUserId) return
    setSavingUserRoles(true)
    setError('')
    setSuccess('')
    try {
      await request(`/api/v1/roles/users/${selectedUserId}/roles`, {
        method: 'PUT',
        body: JSON.stringify({ roleIds: selectedUserRoleIds }),
      })
      setSuccess(`Updated assigned roles for ${selectedUser?.fullName}.`)
      await loadAllData()
      await loadUserAccess(selectedUserId)
      await onAccessUpdated?.()
    } catch (requestError) {
      setError(requestError.message)
    } finally {
      setSavingUserRoles(false)
    }
  }

  async function saveUserPageAccess() {
    if (!selectedUserId) return
    setSavingUserAccess(true)
    setError('')
    setSuccess('')
    try {
      const payload = userAccessRows.map((row) => ({
        pageId: row.pageId,
        permissionId: row.permissionId,
        accessMode: row.accessMode,
      }))
      await request(`/api/v1/roles/users/${selectedUserId}/page-access`, {
        method: 'PUT',
        body: JSON.stringify(payload),
      })
      setSuccess(`Saved page access overrides for ${selectedUser?.fullName}.`)
      await loadUserAccess(selectedUserId)
      await onAccessUpdated?.()
    } catch (requestError) {
      setError(requestError.message)
    } finally {
      setSavingUserAccess(false)
    }
  }

  async function unlockUser(targetUser) {
    setError('')
    setSuccess('')
    try {
      await request(`/api/v1/roles/users/${targetUser.userId}/unlock`, { method: 'POST' })
      setSuccess(`Unlocked user "${targetUser.userName}".`)
      await loadAllData()
    } catch (requestError) {
      setError(requestError.message)
    }
  }

  async function toggleUserActive(targetUser) {
    setError('')
    setSuccess('')
    try {
      await request(`/api/v1/users/${targetUser.userId}/status`, {
        method: 'PUT',
        body: JSON.stringify({ isActive: !targetUser.isActive }),
      })
      setSuccess(`${targetUser.isActive ? 'Deactivated' : 'Activated'} user "${targetUser.userName}".`)
      await loadAllData()
    } catch (requestError) {
      setError(requestError.message)
    }
  }

  async function createUser(event) {
    event.preventDefault()
    if (newUserRoleIds.length === 0) {
      setError('Select at least one role.')
      return
    }
    setCreatingUser(true)
    setError('')
    setSuccess('')
    try {
      let created
      if (isNewFranchiseUser) {
        created = await submitFranchiseWithBranch({
          token,
          fullName: newUserFullName,
          userName: newUserName,
          email: newUserEmail,
          password: newUserPassword,
          roleIds: newUserRoleIds,
          branchForm: newFranchiseBranch,
          pdfFile: newFranchisePdf,
        })
        setSuccess(`Franchisee "${newUserName.trim()}" & new branch "${newFranchiseBranch.branchName.trim()} (${newFranchiseBranch.branchCode.trim().toUpperCase()})" created.`)
        setNewFranchiseBranch(emptyFranchiseBranch())
        setNewFranchisePdf(null)
        setNewFranchisePdfKey((k) => k + 1)
      } else {
        created = await request('/api/v1/roles/users', {
          method: 'POST',
          body: JSON.stringify({
            fullName: newUserFullName,
            userName: newUserName,
            email: newUserEmail || null,
            password: newUserPassword,
            branchId: newUserBranchId ? Number(newUserBranchId) : null,
            isActive: true,
            roleIds: newUserRoleIds,
          }),
        })
        setSuccess(`User "${newUserName.trim()}" created.`)
      }
      setNewUserFullName('')
      setNewUserName('')
      setNewUserEmail('')
      setNewUserPassword('')
      setNewUserRoleIds([])
      setShowAddUser(false)
      await loadAllData()
      if (created?.userId) setSelectedUserId(created.userId)
    } catch (requestError) {
      setError(requestError.message)
    } finally {
      setCreatingUser(false)
    }
  }

  async function openFranchisePdf(targetUser) {
    setError('')
    try {
      const url = await fetchFranchisePdfBlobUrl(token, targetUser.branchId)
      setDocPreview((prev) => {
        if (prev?.url) URL.revokeObjectURL(prev.url)
        return {
          url,
          title: targetUser.branchName || targetUser.fullName,
          fileName: targetUser.franchiseDocumentName || `${targetUser.branchCode || 'franchise'}-docs.pdf`,
        }
      })
    } catch (requestError) {
      setError(requestError.message)
    }
  }

  function closeDocPreview() {
    setDocPreview((prev) => {
      if (prev?.url) URL.revokeObjectURL(prev.url)
      return null
    })
  }

  if (!isSuperAdmin) {
    return <UsersStaffSection token={token} permissions={permissions} />
  }

  const franchiseOwnerRole = roles.find((r) => r.roleName.toLowerCase() === 'franchise owner')

  function openAddFranchisee() {
    setActiveTab('users')
    setShowAddUser(true)
    if (franchiseOwnerRole) {
      setNewUserRoleIds([franchiseOwnerRole.roleId])
    }
    setError('')
    setSuccess('')
  }

  function toggleStandardAddUser() {
    if (showAddUser && !isNewFranchiseUser) {
      setShowAddUser(false)
      return
    }
    setActiveTab('users')
    setShowAddUser(true)
    if (franchiseOwnerRole) {
      setNewUserRoleIds((prev) => prev.filter((id) => id !== franchiseOwnerRole.roleId))
    }
    setError('')
    setSuccess('')
  }

  return (
    <section className="panel role-management">
      <div className="panel-header">
        <div>
          <small>Super Admin entitlement</small>
          <h2>Role & Page Access Management</h2>
        </div>
        <div className="rbac-header-badges">
          <span className="role-count">{roles.length} roles</span>
          {isSuperAdmin && <span className="role-count rbac-user-count">{users.length} users</span>}
        </div>
      </div>

      {isSuperAdmin && (
        <div className="rbac-tabs" role="tablist" aria-label="Role and user access sections">
          <button type="button" role="tab" aria-selected={activeTab === 'roles'}
            className={activeTab === 'roles' ? 'active' : ''}
            onClick={() => { setActiveTab('roles'); setError(''); setSuccess('') }}>
            Roles &amp; Role Page Access
          </button>
          <button type="button" role="tab" aria-selected={activeTab === 'users' && !(showAddUser && isNewFranchiseUser)}
            className={activeTab === 'users' && !(showAddUser && isNewFranchiseUser) ? 'active' : ''}
            onClick={() => { setActiveTab('users'); setError(''); setSuccess('') }}>
            Users &amp; User Page Access
          </button>
          <button type="button"
            className={`rbac-franchise-shortcut ${activeTab === 'users' && showAddUser && isNewFranchiseUser ? 'active' : ''}`}
            onClick={openAddFranchisee}>
            + Add Franchisee &amp; Branch
          </button>
        </div>
      )}

      {error && <div className="login-error" role="alert">{error}</div>}
      {success && <div className="registration-success" role="status">{success}</div>}

      {activeTab === 'roles' && (
        <>
          <p className="role-intro">
            Add or update roles, activate or deactivate custom roles, and enable or disable access for every page per role.
          </p>

          {(canAdd || (editingId && canEdit)) && (
            <form className="role-form" onSubmit={saveRole}>
              <h3>{editingId ? 'Update role' : 'Add new role'}</h3>
              <div className="role-form-fields">
                <label>Role name<input required maxLength={100} placeholder="e.g. Coordinator" value={roleName} onChange={(event) => setRoleName(event.target.value)} /></label>
                <label>Description<input maxLength={500} placeholder="Role responsibilities" value={description} onChange={(event) => setDescription(event.target.value)} /></label>
                <label className="active-role">
                  <input type="checkbox" checked={active} disabled={Boolean(editingId && selectedRole?.isSystemRole)}
                    onChange={(event) => setActive(event.target.checked)} /> Active
                </label>
                <div className="role-form-actions">
                  <button type="submit" className="role-primary" disabled={editingId ? !canEdit : !canAdd}>
                    {editingId ? 'Save changes' : 'Create role'}
                  </button>
                  {editingId && <button type="button" onClick={clearForm}>Cancel</button>}
                </div>
              </div>
            </form>
          )}

          {loading ? <p className="role-state">Loading roles…</p> : roles.length === 0 ? <p className="role-state">No roles found.</p> : (
            <div className="table-responsive">
              <table className="table role-table align-middle">
                <thead><tr><th>Role</th><th>Description</th><th>Type</th><th>Status</th><th>Actions</th></tr></thead>
                <tbody>{roles.map((role) => (
                  <tr key={role.roleId} className={selectedRoleId === role.roleId ? 'rbac-selected-row' : ''}>
                    <td><strong>{role.roleName}</strong></td>
                    <td>{role.description || '—'}</td>
                    <td>{role.isSystemRole ? 'System' : 'Custom'}</td>
                    <td><span className={`status ${role.isActive ? '' : 'pending'}`}>{role.isActive ? 'Active' : 'Inactive'}</span></td>
                    <td className="role-actions">
                      {isSuperAdmin && (
                        <button type="button" className={selectedRoleId === role.roleId ? 'role-primary' : ''}
                          onClick={() => setSelectedRoleId(role.roleId)}>
                          Page Access
                        </button>
                      )}
                      {canEdit && <button type="button" onClick={() => startEdit(role)}>Edit</button>}
                      {canDelete && !role.isSystemRole && <button type="button" className="delete-role" onClick={() => deleteRole(role)}>Delete</button>}
                    </td>
                  </tr>
                ))}</tbody>
              </table>
            </div>
          )}

          {isSuperAdmin && selectedRole && (
            <div className="rbac-matrix-card">
              <div className="rbac-matrix-header">
                <div>
                  <small>Per-role page access</small>
                  <h3>{selectedRole.roleName} — Page Permissions</h3>
                </div>
                <div className="rbac-bulk-actions">
                  <button type="button" onClick={() => setAllRolePages(true)}>Enable All Pages</button>
                  <button type="button" onClick={() => setAllRolePages(false)}>Disable All Pages</button>
                  <button type="button" className="role-primary" disabled={savingRolePerms || roleMatrixLoading}
                    onClick={saveRolePermissions}>
                    {savingRolePerms ? 'Saving…' : 'Save Page Access'}
                  </button>
                </div>
              </div>

              {selectedRole.isSystemRole && (
                <p className="rbac-note">Super Admin always keeps access to Role Management so administration cannot be locked out.</p>
              )}

              {roleMatrixLoading ? <p className="role-state">Loading page permissions…</p> : (
                <div className="table-responsive">
                  <table className="table rbac-matrix-table align-middle">
                    <thead>
                      <tr>
                        <th>Page</th>
                        <th>Page Access</th>
                        <th>View</th>
                        <th>Add</th>
                        <th>Edit</th>
                        <th>Delete</th>
                      </tr>
                    </thead>
                    <tbody>
                      {groupedRolePages.map((page) => {
                        const lockedAdminPage = selectedRole.isSystemRole && page.routePath === '/admin/roles'
                        return (
                          <tr key={page.pageId}>
                            <td>
                              <strong>{page.pageName}</strong>
                              <small>{page.moduleName} • {page.routePath}</small>
                            </td>
                            <td>
                              <button type="button"
                                disabled={lockedAdminPage}
                                className={`access-pill ${page.pageEnabled ? 'enabled' : 'disabled'}`}
                                onClick={() => toggleRolePageAccess(page.pageId, !page.pageEnabled)}>
                                {page.pageEnabled ? 'Enabled' : 'Disabled'}
                              </button>
                            </td>
                            {['View', 'Add', 'Edit', 'Delete'].map((permName) => {
                              const cell = page.perms.find((p) => p.permissionName === permName)
                              return (
                                <td key={permName}>
                                  {cell ? (
                                    <label className="rbac-check">
                                      <input type="checkbox"
                                        checked={cell.isGranted}
                                        disabled={lockedAdminPage}
                                        onChange={() => toggleRolePermission(page.pageId, cell.permissionId)} />
                                    </label>
                                  ) : '—'}
                                </td>
                              )
                            })}
                          </tr>
                        )
                      })}
                    </tbody>
                  </table>
                </div>
              )}
            </div>
          )}
        </>
      )}

      {isSuperAdmin && activeTab === 'users' && (
        <>
          <div className="rbac-users-toolbar">
            <p className="role-intro">
              Assign roles to users, add new Franchisees (with a new branch &amp; single PDF documentation), or configure per-user page overrides.
            </p>
            <div className="rbac-bulk-actions">
              <button type="button" className="role-primary" onClick={openAddFranchisee}>
                + Add Franchisee &amp; Branch
              </button>
              <button type="button" onClick={toggleStandardAddUser}>
                {showAddUser && !isNewFranchiseUser ? 'Close Add User' : '+ Add Staff / Admin User'}
              </button>
              {showAddUser && (
                <button type="button" onClick={() => setShowAddUser(false)}>Close Form</button>
              )}
            </div>
          </div>

          {showAddUser && (
            <form className="role-form rbac-add-user-form" onSubmit={createUser}>
              <h3>{isNewFranchiseUser ? 'Add Franchisee & New Branch (Single PDF Documentation)' : 'Create User / Staff'}</h3>
              <div className="rbac-user-form-grid">
                <label>Full name<input required maxLength={150} value={newUserFullName} onChange={(e) => setNewUserFullName(e.target.value)} /></label>
                <label>Username<input required maxLength={100} value={newUserName} onChange={(e) => setNewUserName(e.target.value)} /></label>
                <label>Email<input type="email" maxLength={255} value={newUserEmail} onChange={(e) => setNewUserEmail(e.target.value)} /></label>
                <label>Password<input type="password" required minLength={8} autoComplete="new-password" value={newUserPassword} onChange={(e) => setNewUserPassword(e.target.value)} /></label>
                {!isNewFranchiseUser && (
                  <label>Branch
                    <select value={newUserBranchId} onChange={(e) => setNewUserBranchId(e.target.value)}>
                      {catalog.branches.map((branch) => (
                        <option key={branch.branchId} value={branch.branchId}>{branch.branchName} ({branch.branchCode})</option>
                      ))}
                    </select>
                  </label>
                )}
              </div>
              <div className="rbac-role-picker">
                <span>Assign initial roles:</span>
                <div className="rbac-role-chips">
                  {roles.filter((r) => r.isActive).map((role) => {
                    const checked = newUserRoleIds.includes(role.roleId)
                    return (
                      <button type="button" key={role.roleId}
                        className={`role-chip ${checked ? 'selected' : ''}`}
                        onClick={() => setNewUserRoleIds((prev) => checked ? prev.filter((id) => id !== role.roleId) : [...prev, role.roleId])}>
                        {role.roleName}
                      </button>
                    )
                  })}
                </div>
              </div>
              {isNewFranchiseUser && (
                <FranchiseBranchFields
                  branchForm={newFranchiseBranch}
                  onChange={setNewFranchiseBranch}
                  pdfFile={newFranchisePdf}
                  onPdfSelect={setNewFranchisePdf}
                  pdfInputKey={newFranchisePdfKey}
                  onError={setError}
                />
              )}
              <div className="role-form-actions">
                <button type="submit" className="role-primary" disabled={creatingUser}>
                  {creatingUser ? 'Creating…' : isNewFranchiseUser ? 'Create Franchisee & Branch' : 'Create User'}
                </button>
              </div>
            </form>
          )}

          <div className="table-responsive">
            <table className="table role-table align-middle">
              <thead><tr><th>User</th><th>Username</th><th>Branch</th><th>Assigned Roles</th><th>Status</th><th>Action</th></tr></thead>
              <tbody>
                {users.map((u) => (
                  <tr key={u.userId} className={selectedUserId === u.userId ? 'rbac-selected-row' : ''}>
                    <td><strong>{u.fullName}</strong><small>{u.email || '—'}</small></td>
                    <td>@{u.userName}</td>
                    <td>{u.branchName ? `${u.branchName}${u.branchCode ? ` (${u.branchCode})` : ''}` : 'All Branches'}</td>
                    <td>{u.roleNames || 'No roles assigned'}</td>
                    <td>
                      <span className={`status ${u.isLocked ? 'pending' : u.isActive ? '' : 'pending'}`}>
                        {u.isLocked ? 'Locked' : u.isActive ? 'Active' : 'Inactive'}
                      </span>
                    </td>
                    <td className="role-actions">
                      <button type="button" className={selectedUserId === u.userId ? 'role-primary' : ''}
                        onClick={() => { setSelectedUserId(u.userId); setSelectedUserRoleIds(u.roleIds || []) }}>
                        Manage Access
                      </button>
                      {u.hasFranchiseDocument && u.branchId && (
                        <button type="button" onClick={() => openFranchisePdf(u)}>
                          View PDF
                        </button>
                      )}
                      {u.userId !== user?.userId && (
                        <button type="button" onClick={() => toggleUserActive(u)}>
                          {u.isActive ? 'Deactivate' : 'Activate'}
                        </button>
                      )}
                      {u.isLocked && (
                        <button type="button" onClick={() => unlockUser(u)}>Unlock</button>
                      )}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>

          {selectedUser && (
            <div className="rbac-matrix-card">
              <div className="rbac-user-roles-box">
                <div>
                  <small>User role assignment</small>
                  <h3>{selectedUser.fullName} (@{selectedUser.userName})</h3>
                </div>
                <div className="rbac-role-chips">
                  {roles.filter((r) => r.isActive).map((role) => {
                    const checked = selectedUserRoleIds.includes(role.roleId)
                    return (
                      <button type="button" key={role.roleId}
                        className={`role-chip ${checked ? 'selected' : ''}`}
                        onClick={() => toggleSelectedUserRole(role.roleId)}>
                        {role.roleName}
                      </button>
                    )
                  })}
                </div>
                <button type="button" className="role-primary" disabled={savingUserRoles} onClick={saveUserRoles}>
                  {savingUserRoles ? 'Saving Roles…' : 'Save User Roles'}
                </button>
              </div>

              <div className="rbac-matrix-header">
                <div>
                  <small>Per-user page overrides</small>
                  <h3>Page Access Overrides</h3>
                </div>
                <div className="rbac-bulk-actions">
                  <button type="button" onClick={() => setAllUserPagesMode('Inherit')}>Reset to Role Defaults</button>
                  <button type="button" onClick={() => setAllUserPagesMode('Allow')}>Enable All Pages</button>
                  <button type="button" onClick={() => setAllUserPagesMode('Deny')}>Disable All Pages</button>
                  <button type="button" className="role-primary" disabled={savingUserAccess || userAccessLoading}
                    onClick={saveUserPageAccess}>
                    {savingUserAccess ? 'Saving…' : 'Save User Access'}
                  </button>
                </div>
              </div>

              {userAccessLoading ? <p className="role-state">Loading user page access…</p> : (
                <div className="table-responsive">
                  <table className="table rbac-matrix-table align-middle">
                    <thead>
                      <tr>
                        <th>Page</th>
                        <th>Role Default</th>
                        <th>Page Access Override</th>
                        <th>Granular Overrides (View / Add / Edit / Delete)</th>
                        <th>Effective</th>
                      </tr>
                    </thead>
                    <tbody>
                      {groupedUserPages.map((page) => {
                        const lockOwnRoleAdmin = selectedUser.userId === user?.userId && page.routePath === '/admin/roles'
                        return (
                          <tr key={page.pageId}>
                            <td>
                              <strong>{page.pageName}</strong>
                              <small>{page.moduleName} • {page.routePath}</small>
                            </td>
                            <td>
                              <span className={`status ${page.roleDefault ? '' : 'pending'}`}>
                                {page.roleDefault ? 'Allowed' : 'Denied'}
                              </span>
                            </td>
                            <td>
                              <div className="tristate-group">
                                {['Inherit', 'Allow', 'Deny'].map((mode) => (
                                  <button type="button" key={mode}
                                    disabled={lockOwnRoleAdmin && mode === 'Deny'}
                                    className={`tristate-btn ${mode.toLowerCase()} ${page.pageAccessMode === mode ? 'active' : ''}`}
                                    onClick={() => setUserPageAccessMode(page.pageId, mode)}>
                                    {mode === 'Allow' ? 'Enable' : mode === 'Deny' ? 'Disable' : 'Inherit'}
                                  </button>
                                ))}
                              </div>
                            </td>
                            <td>
                              <div className="granular-overrides">
                                {page.perms.map((perm) => (
                                  <label key={perm.permissionId} className="granular-select-wrap">
                                    <span>{perm.permissionName}</span>
                                    <select value={perm.accessMode}
                                      disabled={lockOwnRoleAdmin && perm.permissionName === 'View'}
                                      onChange={(e) => setUserPermissionMode(page.pageId, perm.permissionId, e.target.value)}>
                                      <option value="Inherit">Inherit ({perm.roleGranted ? 'Yes' : 'No'})</option>
                                      <option value="Allow">Enable</option>
                                      <option value="Deny">Disable</option>
                                    </select>
                                  </label>
                                ))}
                              </div>
                            </td>
                            <td>
                              <span className={`access-pill static ${page.effectiveEnabled ? 'enabled' : 'disabled'}`}>
                                {page.effectiveEnabled ? 'Enabled' : 'Disabled'}
                              </span>
                            </td>
                          </tr>
                        )
                      })}
                    </tbody>
                  </table>
                </div>
              )}
            </div>
          )}
        </>
      )}

      <FranchiseDocModal preview={docPreview} onClose={closeDocPreview} />
    </section>
  )
}

function App() {
  const [token, setToken] = useState(() => sessionStorage.getItem('gyanodaya.accessToken') || '')
  const [user, setUser] = useState(() => {
    try {
      return JSON.parse(sessionStorage.getItem('gyanodaya.user') || 'null')
    } catch {
      return null
    }
  })
  const [activePage, setActivePage] = useState(() =>
    menuItems.find((item) => pageHash(item.label) === decodeURIComponent(window.location.hash.slice(1)))?.label || 'Dashboard')
  const [sessionNotice, setSessionNotice] = useState('')
  const [showLogin, setShowLogin] = useState(() => window.location.hash === '#login')
  const [funEnabled, setFunEnabled] = useState(() => localStorage.getItem('gyanodaya.funMode') !== 'false')
  const cursorCapable = useCursorCapable()
  const fxLayerRef = useRef(null)
  const customCursorActive = funEnabled && cursorCapable

  function toggleFunMode() {
    setFunEnabled((prev) => {
      const next = !prev
      localStorage.setItem('gyanodaya.funMode', String(next))
      return next
    })
  }

  useEffect(() => {
    function syncPageFromUrl() {
      const current = menuItems.find((item) => pageHash(item.label) === decodeURIComponent(window.location.hash.slice(1)))
      setActivePage(current?.label || 'Dashboard')
    }
    function handleSessionRefreshed(event) {
      if (event.detail?.accessToken) {
        setToken(event.detail.accessToken)
        if (event.detail.user) setUser(event.detail.user)
        setSessionNotice('')
      }
    }
    function handleSessionExpired() {
      setToken('')
      setUser(null)
      setShowLogin(true)
      setSessionNotice('Your session has expired. Please sign in again.')
    }
    window.addEventListener('hashchange', syncPageFromUrl)
    window.addEventListener('gyanodaya:session-refreshed', handleSessionRefreshed)
    window.addEventListener('gyanodaya:session-expired', handleSessionExpired)
    return () => {
      window.removeEventListener('hashchange', syncPageFromUrl)
      window.removeEventListener('gyanodaya:session-refreshed', handleSessionRefreshed)
      window.removeEventListener('gyanodaya:session-expired', handleSessionExpired)
    }
  }, [])

  const refreshAccess = useCallback(async () => {
    if (!token) return
    try {
      const access = await getApiData(token, '/api/v1/auth/access')
      setUser((prev) => {
        if (!prev) return prev
        const updated = { ...prev, roles: access.roles || [], permissions: access.permissions || {} }
        sessionStorage.setItem('gyanodaya.user', JSON.stringify(updated))
        return updated
      })
    } catch (error) {
      console.error('Could not refresh access:', error)
    }
  }, [token])

  useEffect(() => {
    if (!token) return
    let active = true
    apiFetch(token, '/api/v1/auth/access')
      .then(async (response) => {
        if (!response.ok) throw new Error(`Could not refresh access (${response.status}).`)
        return response.json()
      })
      .then((access) => {
        if (!active || !access) return
        setUser((prev) => {
          if (!prev) return prev
          const updated = { ...prev, roles: access.roles || [], permissions: access.permissions || {} }
          sessionStorage.setItem('gyanodaya.user', JSON.stringify(updated))
          return updated
        })
      })
      .catch((error) => {
        console.error('Could not refresh access:', error)
      })
    return () => { active = false }
  }, [token])

  function handleLogin(result) {
    sessionStorage.setItem('gyanodaya.accessToken', result.accessToken)
    const signedInUser = {
      fullName: result.fullName,
      userId: result.userId ?? result.studentId,
      studentId: result.studentId ?? null,
      admissionNumber: result.admissionNumber ?? null,
      registrationNumber: result.registrationNumber ?? null,
      branchId: result.branchId ?? null,
      branchName: result.branchName ?? null,
      courseName: result.courseName ?? null,
      roles: result.roles || [],
      permissions: result.permissions || {},
    }
    sessionStorage.setItem('gyanodaya.user', JSON.stringify(signedInUser))
    setSessionNotice('')
    setToken(result.accessToken)
    setUser(signedInUser)
    if (result.studentId) {
      setActivePage('Student Exams')
      window.location.hash = pageHash('Student Exams')
    }
  }

  async function logout() {
    try {
      await fetch(`${API_URL}/api/v1/auth/logout`, {
        method: 'POST',
        credentials: 'include',
        headers: { Authorization: `Bearer ${token}` },
      })
    } catch (error) {
      console.error('Logout request failed:', error)
    } finally {
      sessionStorage.removeItem('gyanodaya.accessToken')
      sessionStorage.removeItem('gyanodaya.user')
      setToken('')
      setUser(null)
      setShowLogin(false)
      setActivePage('Dashboard')
      window.history.replaceState(null, '', window.location.pathname)
    }
  }

  function navigateToPage(page) {
    window.location.hash = pageHash(page)
    setActivePage(page)
    window.scrollTo({ top: 0, behavior: 'smooth' })
  }

  const visibleMenuItems = menuItems.filter((item) =>
    !item.path || user?.permissions?.[item.path]?.includes('View'))
  const firstAdminPath = visibleMenuItems.find((item) => item.path === '/masters' || item.path === '/admin/roles')?.path
  const currentPage = visibleMenuItems.some((item) => item.label === activePage)
    ? activePage
    : (visibleMenuItems[0]?.label || '')

  if (!token) {
    return (
      <>
        <FunCursorLayer enabled={customCursorActive} fxLayerRef={fxLayerRef} />
        {showLogin ? (
          <Login
            onLogin={handleLogin}
            notice={sessionNotice}
            funEnabled={funEnabled}
            onToggleFun={toggleFunMode}
            customCursorActive={customCursorActive}
            onCelebrate={(cx, cy, count = 14) => triggerBurstAt(fxLayerRef.current, cx, cy, count)}
            onBack={() => {
              setShowLogin(false)
              setSessionNotice('')
              window.history.replaceState(null, '', window.location.pathname)
            }}
          />
        ) : (
          <PublicLanding
            apiUrl={API_URL}
            funEnabled={funEnabled}
            onToggleFun={toggleFunMode}
            sharedFxLayerRef={fxLayerRef}
            onGoToLogin={() => {
              setShowLogin(true)
              window.location.hash = 'login'
            }}
          />
        )}
      </>
    )
  }

  return (
    <div className={`app-shell ${customCursorActive ? 'pub-custom-cursor-active' : ''}`}>
      <FunCursorLayer enabled={customCursorActive} fxLayerRef={fxLayerRef} />
      <aside className="sidebar">
        <div className="brand">
          <img src="/gyanodaya-logo.png" alt="Gyanodaya Academy" className="brand-logo" />
          <div><strong>Gyanodaya</strong><small>Academy</small></div>
        </div>
        <nav aria-label="Main navigation">
          {visibleMenuItems.map((item) => (
            <div className="nav-item" key={item.label}>
              {item.path === firstAdminPath && <small className="nav-section">ADMINISTRATION</small>}
              <button className={currentPage === item.label ? 'active' : ''}
                onClick={() => navigateToPage(item.label)}>
                <span className="nav-icon">{item.icon}</span>{item.label}
              </button>
            </div>
          ))}
        </nav>
        {funEnabled && (
          <AppOwlBuddy onCelebrate={(cx, cy) => triggerBurstAt(fxLayerRef.current, cx, cy, 14)} />
        )}
        <div className="sidebar-footer">
          <div className="sidebar-user">
            <strong>{user?.fullName || 'Signed in'}</strong>
            <small>{user?.roles?.join(', ') || 'Member'}</small>
          </div>
          <button onClick={logout}>Sign out</button>
        </div>
      </aside>

      <main>
        <header className="topbar">
          <div>
            <small>{todayLabel}</small>
            <h1 key={currentPage || 'restricted'} className="topbar-title">{currentPage || 'Access Restricted'}</h1>
          </div>
          <div className="profile">
            <button
              type="button"
              className={`app-fx-toggle ${funEnabled ? 'is-on' : ''}`}
              onClick={toggleFunMode}
              title="Toggle animated cartoon buddy & custom sparkle cursor">
              {funEnabled ? '✨ Fun: ON' : '✨ Fun: OFF'}
            </button>
            <div className="profile-identity">
              <strong>{user?.fullName || 'Admin'}</strong>
              <small>{user?.roles?.join(', ') || 'Member'}</small>
            </div>
            <button className="topbar-logout" onClick={logout}>Sign out</button>
          </div>
        </header>

        <div className="page-stage" key={currentPage || 'restricted'}>
          {!currentPage ? (
            <section className="panel module-panel module-empty">
              <span className="module-icon">⚿</span>
              <h2>No pages enabled</h2>
              <p>Your account currently has no enabled pages. Contact your Super Administrator to enable access.</p>
            </section>
          ) : currentPage === 'Dashboard' ? <Dashboard token={token} /> :
            currentPage === 'Attendance' ? (
              <AttendancePage
                token={token}
                user={user}
                permissions={user?.permissions?.['/attendance'] || []}
                getApiData={getApiData}
                requestJson={requestJson}
                exportToExcel={exportToExcel}
                exportToPdf={exportToPdf}
              />
            ) : currentPage === 'Exams' ? (
              <AdminExamsPage
                token={token}
                user={user}
                permissions={user?.permissions?.['/exams'] || []}
                getApiData={getApiData}
                requestJson={requestJson}
              />
            ) : currentPage === 'Student Exams' ? (
              <StudentExamPortal
                token={token}
                user={user}
                getApiData={getApiData}
                requestJson={requestJson}
              />
            ) : currentPage === 'Role Management'
              ? <RoleManagement token={token} user={user} permissions={user?.permissions?.['/admin/roles'] || []} onAccessUpdated={refreshAccess} />
              : <ModulePage page={currentPage} token={token} user={user}
                  permissions={user?.permissions?.[menuItems.find((item) => item.label === currentPage)?.path] || []}
                  onNavigate={navigateToPage} />}
        </div>
      </main>
    </div>
  )
}

export default App
