import { useEffect, useRef, useState } from 'react'
import './PublicLanding.css'
import FunCursorLayer from './FunCursorLayer.jsx'
import { triggerBurstAt, useCursorCapable } from './funCursorUtils.js'
import {
  CertiMedalCartoon,
  GyanuMascot,
  HeroFloatingDoodles,
  LaptopBuddyCartoon,
} from './LandingCartoons.jsx'

const SAMPLE_NOTICES = [
  {
    date: 'Admission Open',
    title: 'ADCA / DCA / PGDCA ADMISSION OPEN',
    meta: 'Apply at any Gyanodaya Academy branch or Head Office',
  },
  {
    date: 'NIELIT Program',
    title: "NIELIT 'O' LEVEL ADMISSION OPEN",
    meta: 'Lab practicals, project guidance & exam preparation',
  },
  {
    date: 'Certification',
    title: 'OS-CIT, Tally & Vocational Career Tracks',
    meta: 'Online certificate verification enabled across all centers',
  },
]

const PROGRAM_CATEGORIES = [
  { icon: '💻', title: 'Computer Courses', sub: 'ADCA, DCA & Office' },
  { icon: '🏛️', title: 'Government Courses', sub: 'NIELIT & OS-CIT' },
  { icon: '🎓', title: 'University Courses', sub: 'PGDCA & Degree Prep' },
  { icon: '🌐', title: 'Distance Education', sub: 'Flexible Learning' },
]

const TESTIMONIALS = [
  {
    quote: 'Practical lab sessions in ADCA and Tally helped me build real office confidence right from month one.',
    name: 'Ananya Mohanty',
    course: 'ADCA Student',
  },
  {
    quote: 'Supportive faculty, clear study material, and verified certificates made my learning journey seamless.',
    name: 'Rahul Kumar Patel',
    course: 'PGDCA Graduate',
  },
  {
    quote: 'Structured classes and career-focused computer skills prepared me well for my first office role.',
    name: 'Priyanka Nayak',
    course: "'O' Level Student",
  },
]

export default function PublicLanding({
  apiUrl,
  onGoToLogin,
  funEnabled: funProp,
  onToggleFun,
  sharedFxLayerRef,
}) {
  const [homeData, setHomeData] = useState({
    courses: [],
    stats: { activeCourses: 4, activeBranches: 1, registeredStudents: 1, issuedCertificates: 0 },
    announcement: {
      offersText: 'Early-Bird Scholarship & Special Fee Discounts on ADCA, DCA & PGDCA Admissions — Enroll Today!',
      notificationsText: "ADCA, DCA & NIELIT O Level New Batches Starting Soon • Online Certificate Verification Live!",
      defaultMode: 'Offers',
      isEnabled: true,
    },
  })
  const [toggleModeOverride, setToggleModeOverride] = useState(null)

  const initialVerifyCode = new URLSearchParams(window.location.search).get('verify')?.trim() || ''
  const [certCode, setCertCode] = useState(initialVerifyCode)
  const [certChecking, setCertChecking] = useState(Boolean(initialVerifyCode))
  const [certError, setCertError] = useState('')
  const [certResult, setCertResult] = useState(null)
  const [verifyOpen, setVerifyOpen] = useState(Boolean(initialVerifyCode))
  const [testimonialIndex, setTestimonialIndex] = useState(0)
  const [localFunEnabled, setLocalFunEnabled] = useState(true)
  const funEnabled = funProp !== undefined ? funProp : localFunEnabled
  const toggleFun = onToggleFun || (() => setLocalFunEnabled((prev) => !prev))
  const cursorCapable = useCursorCapable()
  const rootRef = useRef(null)
  const localFxLayerRef = useRef(null)
  const fxLayerRef = sharedFxLayerRef || localFxLayerRef
  const customCursorActive = funEnabled && cursorCapable
  const manageOwnCursor = !sharedFxLayerRef

  useEffect(() => {
    let active = true
    fetch(`${apiUrl}/api/v1/public/home`)
      .then((res) => (res.ok ? res.json() : null))
      .then((data) => {
        if (active && data) setHomeData(data)
      })
      .catch(() => {})
    return () => { active = false }
  }, [apiUrl])

  useEffect(() => {
    const verifyParam = new URLSearchParams(window.location.search).get('verify')?.trim() || ''
    if (!verifyParam) return
    let active = true
    fetch(`${apiUrl}/api/v1/public/verify-certificate?code=${encodeURIComponent(verifyParam)}`)
      .then(async (response) => {
        const body = await response.json().catch(() => ({}))
        if (!response.ok) throw new Error(body.message || 'No matching record found.')
        return body
      })
      .then((data) => {
        if (!active) return
        setCertResult(data)
        const el = document.getElementById('pub-verify')
        if (el) el.scrollIntoView({ behavior: 'smooth', block: 'center' })
      })
      .catch((requestError) => {
        if (active) setCertError(requestError.message || 'Unable to verify certificate right now.')
      })
      .finally(() => {
        if (active) setCertChecking(false)
      })
    return () => { active = false }
  }, [apiUrl])

  useEffect(() => {
    const container = rootRef.current
    if (!container) return
    const items = container.querySelectorAll('.pub-reveal')
    if (!('IntersectionObserver' in window)) {
      items.forEach((el) => el.classList.add('is-visible'))
      return
    }
    const observer = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add('is-visible')
            observer.unobserve(entry.target)
          }
        })
      },
      { threshold: 0.12, rootMargin: '0px 0px -24px 0px' },
    )
    items.forEach((el) => observer.observe(el))
    return () => observer.disconnect()
  }, [homeData.courses.length])

  useEffect(() => {
    const timer = window.setInterval(() => {
      setTestimonialIndex((prev) => (prev + 1) % TESTIMONIALS.length)
    }, 6500)
    return () => window.clearInterval(timer)
  }, [])

  function scrollToSection(id) {
    const el = document.getElementById(id)
    if (el) el.scrollIntoView({ behavior: 'smooth', block: 'start' })
  }

  async function verifyCertificate(event) {
    event.preventDefault()
    if (!certCode.trim()) {
      setCertError('Enter your Admission No., Redg No., or Certificate No.')
      setCertResult(null)
      return
    }
    setCertChecking(true)
    setCertError('')
    setCertResult(null)
    try {
      const response = await fetch(
        `${apiUrl}/api/v1/public/verify-certificate?code=${encodeURIComponent(certCode.trim())}`,
      )
      const body = await response.json().catch(() => ({}))
      if (!response.ok) {
        throw new Error(body.message || 'No matching record found.')
      }
      setCertResult(body)
      if (funEnabled) {
        triggerBurstAt(fxLayerRef.current, window.innerWidth / 2, window.innerHeight * 0.45, 16)
      }
    } catch (requestError) {
      setCertError(requestError.message || 'Unable to verify certificate right now.')
    } finally {
      setCertChecking(false)
    }
  }

  const featuredCourses = homeData.courses.length > 0
    ? homeData.courses
    : [
        { courseId: 1, courseName: 'Diploma in Computer Applications', courseCode: 'DCA', durationMonths: 6, defaultFee: 6500 },
        { courseId: 2, courseName: 'Advanced Diploma in Computer Applications', courseCode: 'ADCA', durationMonths: 12, defaultFee: 12000 },
        { courseId: 3, courseName: 'Post Graduate Diploma in Computer Applications', courseCode: 'PGDCA', durationMonths: 12, defaultFee: 15000 },
      ]

  const currentTestimonial = TESTIMONIALS[testimonialIndex]

  const announcement = homeData.announcement
  const activeTickerMode = toggleModeOverride || announcement?.defaultMode || 'Offers'
  const activeTickerText = activeTickerMode === 'Notifications'
    ? announcement?.notificationsText
    : announcement?.offersText

  return (
    <div className={`pub-shell ${customCursorActive ? 'pub-custom-cursor-active' : ''}`} ref={rootRef}>
      {manageOwnCursor && <FunCursorLayer enabled={customCursorActive} fxLayerRef={fxLayerRef} />}
      <div className="pub-topbar">
        <div className="pub-container pub-topbar-inner">
          <div className="pub-top-contacts">
            <span>📍 Gyanodaya Academy • Odisha</span>
            <span>✉ info@gyanodaya.edu</span>
            <span>📞 +91 7735861212</span>
          </div>
          <div className="pub-top-actions">
            <button
              type="button"
              className="pub-fx-toggle"
              onClick={toggleFun}
              title="Toggle animated cartoons & custom sparkle cursor">
              {funEnabled ? '✨ Fun Mode: ON' : '✨ Fun Mode: OFF'}
            </button>
            <button type="button" className="pub-gold-btn" onClick={() => { setVerifyOpen(true); scrollToSection('pub-verify') }}>
              Check Certificate
            </button>
            <button type="button" className="pub-gold-btn pub-shimmer-btn" onClick={onGoToLogin}>
              Portal Login
            </button>
          </div>
        </div>
      </div>

      <header className="pub-navbar">
        <div className="pub-container pub-navbar-inner">
          <a href="#top" className="pub-brand" onClick={(e) => { e.preventDefault(); window.scrollTo({ top: 0, behavior: 'smooth' }) }}>
            <img src="/gyanodaya-logo.png" alt="Gyanodaya Academy" className="pub-logo-img" />
            <div>
              <strong>Gyanodaya Academy</strong>
              <small>Centre for Excellence</small>
            </div>
          </a>
          <nav className="pub-nav-links" aria-label="Website navigation">
            <button type="button" onClick={() => window.scrollTo({ top: 0, behavior: 'smooth' })}>Home</button>
            <button type="button" onClick={() => scrollToSection('pub-about')}>About Us</button>
            <button type="button" onClick={() => scrollToSection('pub-courses')}>Courses</button>
            <button type="button" onClick={() => scrollToSection('pub-facilities')}>Facilities</button>
            <button type="button" onClick={() => { setVerifyOpen(true); scrollToSection('pub-verify') }}>Verify</button>
            <button type="button" onClick={() => scrollToSection('pub-contact')}>Contact Us</button>
            <button type="button" className="pub-login-cta pub-shimmer-btn" onClick={onGoToLogin}>Login →</button>
          </nav>
        </div>
      </header>

      {announcement?.isEnabled && (
        <div className="pub-toggle-marquee" role="region" aria-label="Offers and Notifications">
          <div className="pub-container pub-toggle-marquee-inner">
            <div className="pub-lr-toggle" role="group" aria-label="Switch between Offers and Notifications">
              <span className={`pub-lr-thumb ${activeTickerMode === 'Notifications' ? 'right' : 'left'}`} aria-hidden="true" />
              <button
                type="button"
                className={activeTickerMode === 'Offers' ? 'active' : ''}
                onClick={() => setToggleModeOverride('Offers')}>
                Offers
              </button>
              <button
                type="button"
                className={activeTickerMode === 'Notifications' ? 'active' : ''}
                onClick={() => setToggleModeOverride('Notifications')}>
                Notifications
              </button>
            </div>
            <span className="pub-live-pill"><i aria-hidden="true" />LIVE</span>
            <div className="pub-marquee-track" title={activeTickerText || ''}>
              <span key={`${activeTickerMode}-${activeTickerText}`} className="pub-marquee-text">
                {activeTickerText}
              </span>
            </div>
          </div>
        </div>
      )}

      <section className="pub-hero" id="top">
        <div className="pub-hero-orb one" aria-hidden="true" />
        <div className="pub-hero-orb two" aria-hidden="true" />
        {funEnabled && <HeroFloatingDoodles />}
        <div className="pub-container pub-hero-grid">
          <div className="pub-hero-showcase pub-anim-rise">
            <div className="pub-crest-aura">
              <img src="/gyanodaya-logo.png" alt="Gyanodaya Academy Crest" className="pub-hero-crest" />
            </div>
            <h3>Gyanodaya Study Ecosystem</h3>
            <p>Authorised Computer Education, Vocational Training &amp; Live Certificate Verification</p>
            <div className="pub-hero-metrics">
              <div className="pub-metric-tile">
                <strong>{homeData.stats.activeCourses}+</strong>
                <span>Career Courses</span>
              </div>
              <div className="pub-metric-tile">
                <strong>{homeData.stats.activeBranches}</strong>
                <span>Study Centers</span>
              </div>
              <div className="pub-metric-tile">
                <strong>{homeData.stats.registeredStudents}</strong>
                <span>Enrolled Students</span>
              </div>
              <div className="pub-metric-tile">
                <strong>{homeData.stats.issuedCertificates}</strong>
                <span>Verified Certificates</span>
              </div>
            </div>
          </div>

          <div className="pub-hero-copy pub-anim-rise delay-1">
            <div className="pub-hero-head-row">
              <div>
                <span className="pub-welcome-script">Welcome to</span>
                <h1>GYANODAYA ACADEMY</h1>
                <div className="pub-slogan-bar">Learn Today. Build Tomorrow.</div>
              </div>
              {funEnabled && (
                <GyanuMascot
                  onCelebrate={(cx, cy) => triggerBurstAt(fxLayerRef.current, cx, cy, 14)}
                />
              )}
            </div>
            <p>
              Empowering Students Through Quality Education, Digital Skills &amp; Career-Oriented Learning.
            </p>
            <div className="pub-earn-pill">✨ Earn While You Learn</div>

            <div className="pub-category-row">
              {PROGRAM_CATEGORIES.map((cat) => (
                <button
                  key={cat.title}
                  type="button"
                  className="pub-cat-box"
                  onClick={(e) => {
                    if (funEnabled) triggerBurstAt(fxLayerRef.current, e.clientX, e.clientY, 8)
                    scrollToSection('pub-courses')
                  }}>
                  <span className="pub-cat-icon" aria-hidden="true">{cat.icon}</span>
                  <strong>{cat.title}</strong>
                  <small>{cat.sub}</small>
                </button>
              ))}
            </div>

            <div className="pub-hero-cta">
              <button type="button" className="pub-btn-primary pub-shimmer-btn" onClick={onGoToLogin}>
                Go to Portal Login →
              </button>
              <button type="button" className="pub-btn-outline" onClick={() => { setVerifyOpen(true); scrollToSection('pub-verify') }}>
                Check Certificate Status
              </button>
            </div>
          </div>
        </div>
      </section>

      <div className="pub-ticker">
        <div className="pub-container pub-ticker-inner">
          <span>★ ADCA / DCA / PGDCA / NIELIT &apos;O&apos; LEVEL Admissions Open</span>
          <span>•</span>
          <span>{homeData.stats.activeCourses} Active Courses &bull; {homeData.stats.activeBranches} Authorized Center(s)</span>
          <span>•</span>
          <span>QR &amp; Verification Key Enabled Certificates</span>
        </div>
      </div>

      <section className="pub-highlights-wrap pub-reveal">
        <div className="pub-container">
          <div className="pub-highlights-box">
            <div className="pub-highlights-title">
              <small>WHY GYANODAYA</small>
              <h2>Best Institute to learn Accounting &amp; IT</h2>
            </div>
            <div className="pub-highlights-cards">
              <button type="button" className="pub-highlight-tile" onClick={() => scrollToSection('pub-courses')}>
                <span className="pub-tile-icon">📚</span>
                <strong>Courses</strong>
                <small>{homeData.stats.activeCourses} Active Programs</small>
              </button>
              <button type="button" className="pub-highlight-tile" onClick={onGoToLogin}>
                <span className="pub-tile-icon">🏛️</span>
                <strong>Franchise</strong>
                <small>Center &amp; Staff Portal</small>
              </button>
              <button type="button" className="pub-highlight-tile" onClick={() => { setVerifyOpen(true); scrollToSection('pub-verify') }}>
                <span className="pub-tile-icon">🎓</span>
                <strong>Certification</strong>
                <small>Instant QR Verification</small>
              </button>
            </div>
          </div>
        </div>
      </section>

      <section className="pub-about-section pub-reveal" id="pub-about">
        <div className="pub-container">
          <div className="pub-about-banner-head">
            <div>
              <small className="pub-kicker">About Us</small>
              <h2>About GYANODAYA ACADEMY</h2>
              <p className="pub-subtitle">Centre for Excellence in Computer, Accounting &amp; Career Education</p>
            </div>
            <div className="pub-about-trust-pills">
              <span>🏛️ Authorized Centers</span>
              <span>💻 100% Practical Labs</span>
              <span>✅ QR Verified Certificates</span>
            </div>
          </div>

          <div className="pub-about-grid">
            <div className="pub-about-copy">
              <p>
                <strong>Gyanodaya Academy</strong> is a premier computer and vocational training institute dedicated to
                equipping students with job-ready digital skills, accounting expertise, and real-world software
                proficiency. Across our Head Office and authorized study centers in Odisha, we combine structured
                curriculum with hands-on lab practice so every learner builds genuine workplace confidence.
              </p>
              <p>
                From foundational courses like <strong>DCA</strong> and <strong>Tally</strong> to career diplomas such
                as <strong>ADCA</strong>, <strong>PGDCA</strong>, and <strong>NIELIT &apos;O&apos; Level</strong>,
                every student benefits from live attendance tracking, an online MCQ examination portal, and centrally
                verifiable QR &amp; key certificates.
              </p>

              <div className="pub-vm-grid">
                <article className="pub-vm-card">
                  <div className="pub-vm-icon" aria-hidden="true">🎯</div>
                  <div>
                    <h4>Our Vision</h4>
                    <p>
                      To build a digitally empowered generation prepared for government, corporate, and entrepreneurial
                      careers through accessible, high-standard computer education.
                    </p>
                  </div>
                </article>
                <article className="pub-vm-card">
                  <div className="pub-vm-icon" aria-hidden="true">🚀</div>
                  <div>
                    <h4>Our Mission</h4>
                    <p>
                      To deliver practical lab-driven training, personal faculty mentorship, transparent online
                      assessments, and authentic certifications at affordable course fees.
                    </p>
                  </div>
                </article>
              </div>

              <h3>Why Students Choose Gyanodaya</h3>
              <div className="pub-specialty-grid">
                <div className="pub-specialty-item">
                  <span>01</span>
                  <div>
                    <strong>Experienced Faculty</strong>
                    <p>Dedicated instructors providing hands-on guidance in software, Tally, and coding labs.</p>
                  </div>
                </div>
                <div className="pub-specialty-item">
                  <span>02</span>
                  <div>
                    <strong>Quality Curriculum</strong>
                    <p>Industry-aligned syllabus with regular practical assignments and online MCQ exams.</p>
                  </div>
                </div>
                <div className="pub-specialty-item">
                  <span>03</span>
                  <div>
                    <strong>Verified Certification</strong>
                    <p>QR &amp; unique key verified completion certificates tracked centrally online.</p>
                  </div>
                </div>
                <div className="pub-specialty-item">
                  <span>04</span>
                  <div>
                    <strong>Personal Attention</strong>
                    <p>Focused batch sizes ensuring one-on-one practical confidence for every student.</p>
                  </div>
                </div>
              </div>

              <div className="pub-about-actions">
                <button type="button" className="pub-btn-primary pub-shimmer-btn" onClick={() => scrollToSection('pub-courses')}>
                  Explore Our Courses →
                </button>
                <button type="button" className="pub-btn-outline" onClick={onGoToLogin}>
                  Student &amp; Staff Login
                </button>
              </div>
            </div>

            <aside className="pub-notice-card">
              <div className="pub-notice-head">
                <h3>Notice Board</h3>
                <span className="pub-notice-live">Updated</span>
              </div>
              <div className="pub-notice-list">
                {SAMPLE_NOTICES.map((notice) => (
                  <article key={notice.title} className="pub-notice-item">
                    <small>{notice.date}</small>
                    <strong>{notice.title}</strong>
                    <p>{notice.meta}</p>
                  </article>
                ))}
              </div>
              <div className="pub-about-mini-stats">
                <div>
                  <strong>{homeData.stats.activeCourses}+</strong>
                  <span>Active Courses</span>
                </div>
                <div>
                  <strong>{homeData.stats.activeBranches}</strong>
                  <span>Study Centers</span>
                </div>
                <div>
                  <strong>{homeData.stats.registeredStudents}</strong>
                  <span>Students</span>
                </div>
              </div>
            </aside>
          </div>
        </div>
      </section>

      <section className="pub-verify-wrap pub-reveal" id="pub-verify">
        <div className="pub-container">
          <div className="pub-verify-banner">
            <div className="pub-verify-top">
              <div className="pub-verify-intro">
                {funEnabled && <CertiMedalCartoon />}
                <div>
                  <small className="pub-verify-tag">INSTANT CREDENTIAL CHECK</small>
                  <h2>Check Certificate Status</h2>
                  <p>Scan the certificate QR code or enter Verification Key, Certificate No., Admission No., or Redg No.</p>
                </div>
              </div>
              {!verifyOpen && (
                <button type="button" className="pub-gold-btn pub-check-btn pub-shimmer-btn" onClick={() => setVerifyOpen(true)}>
                  Check Now →
                </button>
              )}
            </div>

            {verifyOpen && (
              <form className="pub-verify-form" onSubmit={verifyCertificate}>
                <input
                  type="text"
                  maxLength={60}
                  placeholder="Enter Verification Key (KEY-...), Certificate No., or Admission No."
                  value={certCode}
                  onChange={(e) => setCertCode(e.target.value)}
                />
                <button type="submit" className="pub-gold-btn pub-shimmer-btn" disabled={certChecking}>
                  {certChecking ? 'Checking…' : 'Verify Now'}
                </button>
              </form>
            )}

            {certError && <div className="pub-verify-msg error">{certError}</div>}
            {certResult && (
              <div className="pub-verify-msg success">
                <div>
                  <strong>{certResult.studentName}</strong> ({certResult.admissionNumber}
                  {certResult.registrationNumber ? ` / ${certResult.registrationNumber}` : ''})
                  <span> &bull; {certResult.courseName || 'Course'} ({certResult.branchName})</span>
                </div>
                <div className="pub-verify-badge">
                  {certResult.certificateStatus === 'Issued'
                    ? `Issued • ${certResult.certificateNumber}${certResult.verificationKey ? ` • Key: ${certResult.verificationKey}` : ''}`
                    : certResult.certificateStatus
                      ? `Status: ${certResult.certificateStatus}${certResult.verificationKey ? ` • Key: ${certResult.verificationKey}` : ''}`
                      : 'Registered Student (Certificate Not Requested)'}
                </div>
              </div>
            )}
          </div>
        </div>
      </section>

      <section className="pub-courses-section pub-reveal" id="pub-courses">
        <div className="pub-container">
          <div className="pub-section-head">
            <div className="pub-section-head-left">
              {funEnabled && <LaptopBuddyCartoon />}
              <div>
                <small className="pub-kicker">Our Courses</small>
                <h2>Featured courses</h2>
              </div>
            </div>
            <button type="button" className="pub-btn-outline" onClick={onGoToLogin}>
              Manage / Enroll in Portal →
            </button>
          </div>
          <div className="pub-courses-grid">
            {featuredCourses.slice(0, 6).map((course, idx) => (
              <article key={course.courseId} className="pub-course-card" style={{ transitionDelay: `${idx * 60}ms` }}>
                <div className="pub-course-top-row">
                  <span className="pub-course-code">{course.courseCode}</span>
                  <span className="pub-course-dur">{course.durationMonths ? `${course.durationMonths} Months` : 'Flexible'}</span>
                </div>
                <h3>{course.courseName}</h3>
                <p>Hands-on lab sessions, structured practical assessments &amp; verified certification.</p>
                <div className="pub-course-foot">
                  <span>Fee: ₹{Number(course.defaultFee || 0).toLocaleString('en-IN')}</span>
                  <button type="button" onClick={onGoToLogin}>Enroll / Portal →</button>
                </div>
              </article>
            ))}
          </div>
        </div>
      </section>

      <section className="pub-facilities-section pub-reveal" id="pub-facilities">
        <div className="pub-facilities-left">
          <div className="pub-facilities-crest-wrap">
            <img src="/gyanodaya-logo.png" alt="Gyanodaya Academy Crest" />
          </div>
        </div>
        <div className="pub-facilities-right">
          <small className="pub-kicker-light">INFRASTRUCTURE &amp; STANDARDS</small>
          <h2>Our Facilities</h2>
          <div className="pub-facility-list">
            <div className="pub-facility-item">
              <span>🎓</span>
              <div>
                <strong>Global Certificate</strong>
                <p>Online QR &amp; key verifiable certificates across all authorized Gyanodaya Academy centers.</p>
              </div>
            </div>
            <div className="pub-facility-item">
              <span>📖</span>
              <div>
                <strong>Quality Education</strong>
                <p>Structured practical training guided by experienced instructors and labs.</p>
              </div>
            </div>
            <div className="pub-facility-item">
              <span>💻</span>
              <div>
                <strong>Advance Computer Skills</strong>
                <p>Career-ready software, Office, Accounting, Programming, and IT fundamentals.</p>
              </div>
            </div>
          </div>
        </div>
      </section>

      <section className="pub-testimonial-section pub-reveal">
        <div className="pub-container pub-testimonial-inner">
          <small>Testimonial</small>
          <h2>What Student says</h2>
          <div className="pub-testimonial-card" key={testimonialIndex}>
            <blockquote>&ldquo;{currentTestimonial.quote}&rdquo;</blockquote>
            <div className="pub-testimonial-author">
              <strong>{currentTestimonial.name}</strong> — <span>{currentTestimonial.course}</span>
            </div>
          </div>
          <div className="pub-testimonial-nav">
            <button
              type="button"
              className="pub-slide-arrow"
              aria-label="Previous testimonial"
              onClick={() => setTestimonialIndex((prev) => (prev - 1 + TESTIMONIALS.length) % TESTIMONIALS.length)}>
              ‹
            </button>
            <div className="pub-dots">
              {TESTIMONIALS.map((t, idx) => (
                <button
                  type="button"
                  key={t.name}
                  aria-label={`View testimonial ${idx + 1}`}
                  className={idx === testimonialIndex ? 'active' : ''}
                  onClick={() => setTestimonialIndex(idx)}
                />
              ))}
            </div>
            <button
              type="button"
              className="pub-slide-arrow"
              aria-label="Next testimonial"
              onClick={() => setTestimonialIndex((prev) => (prev + 1) % TESTIMONIALS.length)}>
              ›
            </button>
          </div>
        </div>
      </section>

      <section className="pub-join-cta pub-reveal">
        <div className="pub-container pub-join-inner">
          <div>
            <small className="pub-kicker">GET STARTED</small>
            <h2>Join us and Start Growing your computer Skill</h2>
          </div>
          <button type="button" className="pub-btn-primary pub-shimmer-btn" onClick={onGoToLogin}>
            Sign In to Academy Portal →
          </button>
        </div>
      </section>

      <footer className="pub-footer" id="pub-contact">
        <div className="pub-container pub-footer-grid">
          <div className="pub-footer-brand">
            <img src="/gyanodaya-logo.png" alt="Gyanodaya Academy" />
            <p>
              Gyanodaya Academy equips students with practical computer education, career skills, and verified certifications.
            </p>
          </div>
          <div>
            <h4>Sitemap</h4>
            <button type="button" onClick={() => window.scrollTo({ top: 0, behavior: 'smooth' })}>Home</button>
            <button type="button" onClick={() => scrollToSection('pub-about')}>About Us</button>
            <button type="button" onClick={() => scrollToSection('pub-courses')}>Courses</button>
            <button type="button" onClick={() => { setVerifyOpen(true); scrollToSection('pub-verify') }}>Verify Certificate</button>
            <button type="button" onClick={onGoToLogin}>Portal Login</button>
          </div>
          <div>
            <h4>Featured Programs</h4>
            <span>Computer Applications (ADCA / DCA)</span>
            <span>Accounting &amp; Tally</span>
            <span>NIELIT &apos;O&apos; Level &amp; University Courses</span>
          </div>
          <div>
            <h4>Contact Us</h4>
            <span>Head Office, Gyanodaya Academy, Odisha</span>
            <span>+91 7735861212</span>
            <span>info@gyanodaya.edu</span>
          </div>
        </div>
      </footer>
    </div>
  )
}
