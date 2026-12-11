import { useCallback, useEffect, useMemo, useState } from 'react'

const STATUS_OPTIONS = ['Present', 'Absent', 'Late', 'Leave']
const todayIso = () => new Date().toISOString().slice(0, 10)
const thirtyDaysAgoIso = () => {
  const d = new Date()
  d.setDate(d.getDate() - 30)
  return d.toISOString().slice(0, 10)
}

export default function AttendancePage({
  token,
  user,
  permissions = [],
  getApiData,
  requestJson,
  exportToExcel,
  exportToPdf,
}) {
  const [tab, setTab] = useState('mark')
  const [options, setOptions] = useState({ branches: [], batches: [] })
  const [branchId, setBranchId] = useState('')
  const [batchId, setBatchId] = useState('')
  const [attendanceDate, setAttendanceDate] = useState(todayIso)
  const [search, setSearch] = useState('')
  const [sheet, setSheet] = useState([])
  const [drafts, setDrafts] = useState({})
  const [loading, setLoading] = useState(false)
  const [saving, setSaving] = useState(false)
  const [error, setError] = useState('')
  const [success, setSuccess] = useState('')

  // Summary report state
  const [fromDate, setFromDate] = useState(thirtyDaysAgoIso)
  const [toDate, setToDate] = useState(todayIso)
  const [summaryRows, setSummaryRows] = useState([])
  const [summaryLoading, setSummaryLoading] = useState(false)

  const isGlobal = user?.roles?.some((r) => r === 'Super Admin' || r === 'Admin') ?? false
  const canMark = permissions.includes('Add') || permissions.includes('Edit')

  useEffect(() => {
    let active = true
    getApiData(token, '/api/v1/attendance/options')
      .then((data) => {
        if (!active || !data) return
        setOptions(data)
        if (!isGlobal && user?.branchId) {
          setBranchId(String(user.branchId))
        }
      })
      .catch((err) => {
        if (active) setError(err.message || 'Could not load attendance filters.')
      })
    return () => { active = false }
  }, [token, getApiData, isGlobal, user?.branchId])

  const filteredBatches = useMemo(() => {
    return (options.batches || []).filter(
      (b) => !branchId || b.branchId == null || String(b.branchId) === String(branchId),
    )
  }, [options.batches, branchId])

  const loadSheet = useCallback(async () => {
    setLoading(true)
    setError('')
    try {
      const qs = new URLSearchParams()
      if (branchId) qs.set('branchId', branchId)
      if (batchId) qs.set('batchId', batchId)
      if (attendanceDate) qs.set('date', attendanceDate)
      if (search.trim()) qs.set('search', search.trim())
      const data = await getApiData(token, `/api/v1/attendance/sheet?${qs.toString()}`)
      const items = data?.items || []
      setSheet(items)
      const nextDrafts = {}
      for (const row of items) {
        nextDrafts[row.studentId] = {
          status: row.status || 'Present',
          remarks: row.remarks || '',
        }
      }
      setDrafts(nextDrafts)
    } catch (err) {
      setError(err.message || 'Could not load attendance sheet.')
    } finally {
      setLoading(false)
    }
  }, [token, getApiData, branchId, batchId, attendanceDate, search])

  const loadSummary = useCallback(async () => {
    setSummaryLoading(true)
    setError('')
    try {
      const qs = new URLSearchParams()
      if (branchId) qs.set('branchId', branchId)
      if (batchId) qs.set('batchId', batchId)
      if (fromDate) qs.set('fromDate', fromDate)
      if (toDate) qs.set('toDate', toDate)
      if (search.trim()) qs.set('search', search.trim())
      const data = await getApiData(token, `/api/v1/attendance/summary?${qs.toString()}`)
      setSummaryRows(data?.items || [])
    } catch (err) {
      setError(err.message || 'Could not load attendance summary.')
    } finally {
      setSummaryLoading(false)
    }
  }, [token, getApiData, branchId, batchId, fromDate, toDate, search])

  useEffect(() => {
    let active = true
    Promise.resolve().then(() => {
      if (!active) return
      if (tab === 'mark') loadSheet()
      else loadSummary()
    })
    return () => { active = false }
  }, [tab, loadSheet, loadSummary])

  function setStudentStatus(studentId, status) {
    setDrafts((prev) => ({
      ...prev,
      [studentId]: { ...(prev[studentId] || { remarks: '' }), status },
    }))
  }

  function setStudentRemarks(studentId, remarks) {
    setDrafts((prev) => ({
      ...prev,
      [studentId]: { ...(prev[studentId] || { status: 'Present' }), remarks },
    }))
  }

  function markAll(status) {
    setDrafts((prev) => {
      const next = { ...prev }
      for (const row of sheet) {
        next[row.studentId] = { ...(next[row.studentId] || { remarks: '' }), status }
      }
      return next
    })
  }

  async function saveAttendance() {
    if (sheet.length === 0) return
    setSaving(true)
    setError('')
    setSuccess('')
    try {
      const entries = sheet.map((row) => ({
        studentId: row.studentId,
        status: drafts[row.studentId]?.status || 'Present',
        remarks: drafts[row.studentId]?.remarks || '',
      }))
      const res = await requestJson(token, '/api/v1/attendance/mark', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ attendanceDate, entries }),
      })
      setSuccess(res?.message || `Attendance saved for ${entries.length} student(s).`)
      await loadSheet()
    } catch (err) {
      setError(err.message || 'Could not save attendance.')
    } finally {
      setSaving(false)
    }
  }

  const counts = useMemo(() => {
    const c = { Present: 0, Absent: 0, Late: 0, Leave: 0 }
    for (const row of sheet) {
      const st = drafts[row.studentId]?.status || 'Present'
      if (c[st] !== undefined) c[st]++
    }
    return c
  }, [sheet, drafts])

  function handleExportSummary(format) {
    if (summaryRows.length === 0) {
      setError('No attendance summary records to export.')
      return
    }
    if (format === 'excel') {
      exportToExcel(
        summaryRows.map((r) => ({
          'Admission No.': r.admissionNumber,
          'Redg No.': r.registrationNumber || '',
          Student: r.fullName,
          Branch: r.branchName,
          Course: r.courseName ? `${r.courseName} (${r.courseCode})` : '',
          Batch: r.batchName || 'Unassigned',
          'Total Marked': r.totalMarked,
          Present: r.presentDays,
          Absent: r.absentDays,
          Late: r.lateDays,
          Leave: r.leaveDays,
          'Attendance %': `${r.attendancePercent}%`,
        })),
        'Attendance',
        `attendance-report-${fromDate}-to-${toDate}.xlsx`,
      )
    } else {
      exportToPdf(
        'Gyanodaya Academy — Student Attendance Report',
        `Period: ${fromDate} to ${toDate} • Students: ${summaryRows.length}`,
        ['Adm. No.', 'Student', 'Branch', 'Course', 'Batch', 'Marked', 'Present', 'Absent', 'Late', 'Leave', '%'],
        summaryRows.map((r) => [
          r.admissionNumber,
          r.fullName,
          r.branchName,
          r.courseCode || '—',
          r.batchName || '—',
          String(r.totalMarked),
          String(r.presentDays),
          String(r.absentDays),
          String(r.lateDays),
          String(r.leaveDays),
          `${r.attendancePercent}%`,
        ]),
        `attendance-report-${fromDate}-to-${toDate}.pdf`,
      )
    }
  }

  return (
    <section className="panel module-panel">
      <div className="enquiry-toolbar">
        <div className="enquiry-toolbar-left">
          <div>
            <small>Branch &amp; batch wise student tracking</small>
            <h2>Student Attendance</h2>
          </div>
          <div className="rbac-tabs cert-subtabs" role="tablist" aria-label="Attendance views">
            <button
              type="button"
              role="tab"
              aria-selected={tab === 'mark'}
              className={tab === 'mark' ? 'active' : ''}
              onClick={() => { setTab('mark'); setError(''); setSuccess('') }}>
              Mark Attendance
            </button>
            <button
              type="button"
              role="tab"
              aria-selected={tab === 'report'}
              className={tab === 'report' ? 'active' : ''}
              onClick={() => { setTab('report'); setError(''); setSuccess('') }}>
              Attendance Report
            </button>
          </div>
        </div>
      </div>

      <div className="att-filter-bar">
        <label>
          <span>Branch</span>
          <select
            value={branchId}
            disabled={!isGlobal && Boolean(user?.branchId)}
            onChange={(e) => { setBranchId(e.target.value); setBatchId('') }}>
            {isGlobal && <option value="">All Branches</option>}
            {(options.branches || []).map((b) => (
              <option key={b.branchId} value={b.branchId}>{b.branchName} ({b.branchCode})</option>
            ))}
          </select>
        </label>

        <label>
          <span>Batch</span>
          <select value={batchId} onChange={(e) => setBatchId(e.target.value)}>
            <option value="">All Batches</option>
            <option value="-1">No Batch Assigned</option>
            {filteredBatches.map((bt) => (
              <option key={bt.batchId} value={bt.batchId}>
                {bt.batchName}{bt.courseCode ? ` (${bt.courseCode})` : ''}
              </option>
            ))}
          </select>
        </label>

        {tab === 'mark' ? (
          <label>
            <span>Date</span>
            <input type="date" value={attendanceDate} max={todayIso()} onChange={(e) => setAttendanceDate(e.target.value)} />
          </label>
        ) : (
          <>
            <label>
              <span>From Date</span>
              <input type="date" value={fromDate} max={todayIso()} onChange={(e) => setFromDate(e.target.value)} />
            </label>
            <label>
              <span>To Date</span>
              <input type="date" value={toDate} max={todayIso()} onChange={(e) => setToDate(e.target.value)} />
            </label>
          </>
        )}

        <label className="att-search-field">
          <span>Search Student</span>
          <input
            type="search"
            placeholder="Name, Admission No., Redg No..."
            value={search}
            onChange={(e) => setSearch(e.target.value)}
          />
        </label>
      </div>

      {error && <div className="login-error" role="alert">{error}</div>}
      {success && <div className="registration-success" role="status">{success}</div>}

      {tab === 'mark' ? (
        <>
          <div className="att-kpi-row">
            <div className="att-kpi total"><strong>{sheet.length}</strong><span>Students</span></div>
            <div className="att-kpi present"><strong>{counts.Present}</strong><span>Present</span></div>
            <div className="att-kpi absent"><strong>{counts.Absent}</strong><span>Absent</span></div>
            <div className="att-kpi late"><strong>{counts.Late}</strong><span>Late</span></div>
            <div className="att-kpi leave"><strong>{counts.Leave}</strong><span>Leave</span></div>
            {canMark && sheet.length > 0 && (
              <div className="att-bulk-actions">
                <button type="button" className="att-quick-btn" onClick={() => markAll('Present')}>All Present</button>
                <button type="button" className="att-quick-btn" onClick={() => markAll('Absent')}>All Absent</button>
                <button type="button" className="role-primary" disabled={saving} onClick={saveAttendance}>
                  {saving ? 'Saving…' : `Save Attendance (${sheet.length})`}
                </button>
              </div>
            )}
          </div>

          {loading ? (
            <p className="role-state">Loading students…</p>
          ) : sheet.length === 0 ? (
            <p className="role-state">No active students match the selected branch/batch filter.</p>
          ) : (
            <div className="table-responsive">
              <table className="table align-middle">
                <thead>
                  <tr>
                    <th>Student</th>
                    <th>Branch</th>
                    <th>Course / Batch</th>
                    <th>Status ({attendanceDate})</th>
                    <th>Remarks</th>
                    <th>Overall</th>
                  </tr>
                </thead>
                <tbody>
                  {sheet.map((row) => {
                    const current = drafts[row.studentId] || { status: row.status || 'Present', remarks: row.remarks || '' }
                    return (
                      <tr key={row.studentId}>
                        <td>
                          <b>{row.fullName}</b>
                          <small>
                            {row.admissionNumber}{row.registrationNumber ? ` • ${row.registrationNumber}` : ''}
                          </small>
                        </td>
                        <td>{row.branchName}</td>
                        <td>
                          {row.courseCode ? `${row.courseName} (${row.courseCode})` : '—'}
                          <small>{row.batchName || 'No Batch'}</small>
                        </td>
                        <td>
                          <div className="att-status-group" role="group" aria-label={`Status for ${row.fullName}`}>
                            {STATUS_OPTIONS.map((st) => (
                              <button
                                key={st}
                                type="button"
                                disabled={!canMark}
                                className={`att-pill ${st.toLowerCase()} ${current.status === st ? 'active' : ''}`}
                                onClick={() => setStudentStatus(row.studentId, st)}>
                                {st}
                              </button>
                            ))}
                          </div>
                          {!row.attendanceId && <small className="att-unmarked">Not saved yet</small>}
                        </td>
                        <td>
                          <input
                            type="text"
                            maxLength={250}
                            disabled={!canMark}
                            className="att-remark-input"
                            placeholder="Optional note"
                            value={current.remarks}
                            onChange={(e) => setStudentRemarks(row.studentId, e.target.value)}
                          />
                        </td>
                        <td>
                          <strong>{row.presentDays}/{row.totalDays}</strong>
                          <small>P / Total</small>
                        </td>
                      </tr>
                    )
                  })}
                </tbody>
              </table>
            </div>
          )}
        </>
      ) : (
        <>
          <div className="att-report-actions">
            <span className="role-count">{summaryRows.length} students</span>
            <div className="export-actions">
              <button type="button" className="export-btn excel" onClick={() => handleExportSummary('excel')}>Export Excel</button>
              <button type="button" className="export-btn pdf" onClick={() => handleExportSummary('pdf')}>Export PDF</button>
            </div>
          </div>
          {summaryLoading ? (
            <p className="role-state">Loading attendance report…</p>
          ) : summaryRows.length === 0 ? (
            <p className="role-state">No students found for this filter.</p>
          ) : (
            <div className="table-responsive">
              <table className="table align-middle">
                <thead>
                  <tr>
                    <th>Student</th>
                    <th>Branch</th>
                    <th>Course / Batch</th>
                    <th>Marked</th>
                    <th>Present</th>
                    <th>Absent</th>
                    <th>Late</th>
                    <th>Leave</th>
                    <th>Attendance %</th>
                  </tr>
                </thead>
                <tbody>
                  {summaryRows.map((r) => (
                    <tr key={r.studentId}>
                      <td>
                        <b>{r.fullName}</b>
                        <small>{r.admissionNumber}{r.registrationNumber ? ` • ${r.registrationNumber}` : ''}</small>
                      </td>
                      <td>{r.branchName}</td>
                      <td>
                        {r.courseCode ? `${r.courseName} (${r.courseCode})` : '—'}
                        <small>{r.batchName || 'No Batch'}</small>
                      </td>
                      <td>{r.totalMarked}</td>
                      <td><strong>{r.presentDays}</strong></td>
                      <td>{r.absentDays}</td>
                      <td>{r.lateDays}</td>
                      <td>{r.leaveDays}</td>
                      <td>
                        <span className={`att-pct-badge ${Number(r.attendancePercent) >= 75 ? 'good' : Number(r.attendancePercent) >= 50 ? 'warn' : 'low'}`}>
                          {r.attendancePercent}%
                        </span>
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
