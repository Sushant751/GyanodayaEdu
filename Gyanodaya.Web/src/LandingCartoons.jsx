import { useState } from 'react'

const MASCOT_LINES = [
  'Namaste! Ready to learn today? 🚀',
  'ADCA, DCA & PGDCA batches are open! 💻',
  'Scan QR or enter Key to verify certificates! ✅',
  'Earn skills that build your bright future! ⭐',
  'Woohoo! Keep exploring Gyanodaya! 🎉',
]

export function GyanuMascot({ onCelebrate }) {
  const [lineIdx, setLineIdx] = useState(0)
  const [bouncing, setBouncing] = useState(false)

  function handlePoke(event) {
    setLineIdx((prev) => (prev + 1) % MASCOT_LINES.length)
    setBouncing(true)
    window.setTimeout(() => setBouncing(false), 620)
    if (onCelebrate) {
      const rect = event.currentTarget.getBoundingClientRect()
      onCelebrate(rect.left + rect.width / 2, rect.top + 24)
    }
  }

  return (
    <div className={`pub-mascot-wrap ${bouncing ? 'is-cheering' : ''}`}>
      <div className="pub-speech-bubble" role="status" aria-live="polite">
        <span>{MASCOT_LINES[lineIdx]}</span>
      </div>
      <button
        type="button"
        className="pub-mascot-btn"
        onClick={handlePoke}
        title="Click Gyanu the Scholar Owl!"
        aria-label="Interact with Gyanu the Scholar Owl mascot">
        <svg viewBox="0 0 180 180" className="pub-cartoon-svg pub-owl-svg" aria-hidden="true">
          <defs>
            <linearGradient id="owlBodyGrad" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0%" stopColor="#1d64d8" />
              <stop offset="100%" stopColor="#0b2545" />
            </linearGradient>
            <linearGradient id="owlGoldGrad" x1="0" y1="0" x2="1" y2="1">
              <stop offset="0%" stopColor="#ffd84d" />
              <stop offset="100%" stopColor="#f59e0b" />
            </linearGradient>
          </defs>

          {/* Ground shadow */}
          <ellipse cx="90" cy="166" rx="46" ry="8" fill="rgba(11,37,69,0.18)" className="cartoon-shadow" />

          {/* Graduation Cap */}
          <g className="cartoon-cap-tilt">
            <polygon points="90,14 140,31 90,48 40,31" fill="#0b2545" stroke="#f5b700" strokeWidth="2.5" strokeLinejoin="round" />
            <rect x="64" y="34" width="52" height="14" rx="5" fill="#153d70" stroke="#f5b700" strokeWidth="2" />
            <path d="M132,33 L138,56" stroke="#f5b700" strokeWidth="3" strokeLinecap="round" />
            <circle cx="138" cy="58" r="4.5" fill="#ffd84d" />
          </g>

          {/* Left & Right Waving Wings */}
          <path
            d="M44,96 C20,86 14,114 34,128 C44,134 50,124 50,112 Z"
            fill="#153d70"
            stroke="#f5b700"
            strokeWidth="2.5"
            className="cartoon-wing-left"
          />
          <path
            d="M136,96 C160,82 168,108 148,125 C138,133 130,122 130,110 Z"
            fill="#153d70"
            stroke="#f5b700"
            strokeWidth="2.5"
            className="cartoon-wing-right"
          />

          {/* Body */}
          <ellipse cx="90" cy="108" rx="47" ry="49" fill="url(#owlBodyGrad)" stroke="#0b2545" strokeWidth="3" />
          {/* Belly */}
          <ellipse cx="90" cy="122" rx="31" ry="30" fill="#eff6ff" />
          {/* Belly feather lines */}
          <path d="M77,114 Q83,120 89,114 M91,114 Q97,120 103,114 M84,127 Q90,133 96,127" fill="none" stroke="#93c5fd" strokeWidth="2.5" strokeLinecap="round" />

          {/* Ear tufts */}
          <polygon points="48,66 40,48 61,58" fill="#0b2545" />
          <polygon points="132,66 140,48 119,58" fill="#0b2545" />

          {/* Glasses + Eyes */}
          <g className="cartoon-face">
            <circle cx="71" cy="82" r="18" fill="#ffffff" stroke="#f5b700" strokeWidth="4" />
            <circle cx="109" cy="82" r="18" fill="#ffffff" stroke="#f5b700" strokeWidth="4" />
            <line x1="89" y1="82" x2="91" y2="82" stroke="#f5b700" strokeWidth="4" />

            {/* Blinking Pupils */}
            <g className="cartoon-eye-blink">
              <circle cx="72" cy="82" r="8.5" fill="#0b2545" />
              <circle cx="108" cy="82" r="8.5" fill="#0b2545" />
              <circle cx="75" cy="79" r="3" fill="#ffffff" />
              <circle cx="111" cy="79" r="3" fill="#ffffff" />
            </g>

            {/* Cute rosy cheeks */}
            <ellipse cx="52" cy="95" rx="6" ry="3.5" fill="#fda4af" opacity="0.8" />
            <ellipse cx="128" cy="95" rx="6" ry="3.5" fill="#fda4af" opacity="0.8" />

            {/* Beak */}
            <polygon points="84,91 96,91 90,102" fill="url(#owlGoldGrad)" stroke="#b45309" strokeWidth="1.5" strokeLinejoin="round" />
          </g>

          {/* Feet */}
          <path d="M68,154 L62,163 M68,154 L68,164 M68,154 L74,163" stroke="#f5b700" strokeWidth="4" strokeLinecap="round" />
          <path d="M112,154 L106,163 M112,154 L112,164 M112,154 L118,163" stroke="#f5b700" strokeWidth="4" strokeLinecap="round" />

          {/* Sparkles */}
          <path d="M26,48 L29,56 L37,59 L29,62 L26,70 L23,62 L15,59 L23,56 Z" fill="#f5b700" className="cartoon-sparkle s1" />
          <path d="M156,42 L158,48 L164,50 L158,52 L156,58 L154,52 L148,50 L154,48 Z" fill="#38bdf8" className="cartoon-sparkle s2" />
        </svg>
      </button>
    </div>
  )
}

export function LaptopBuddyCartoon() {
  return (
    <div className="pub-buddy-float" aria-hidden="true">
      <svg viewBox="0 0 140 120" className="pub-cartoon-svg pub-laptop-svg">
        <ellipse cx="70" cy="110" rx="44" ry="6" fill="rgba(11,37,69,0.14)" className="cartoon-shadow" />
        {/* Laptop screen */}
        <rect x="26" y="20" width="88" height="62" rx="11" fill="#0b2545" stroke="#f5b700" strokeWidth="3" />
        <rect x="33" y="27" width="74" height="48" rx="6" fill="#dbeafe" />
        {/* Cute blinking eyes */}
        <g className="cartoon-eye-blink">
          <circle cx="55" cy="48" r="5.5" fill="#0b2545" />
          <circle cx="85" cy="48" r="5.5" fill="#0b2545" />
          <circle cx="57" cy="46" r="2" fill="#ffffff" />
          <circle cx="87" cy="46" r="2" fill="#ffffff" />
        </g>
        {/* Rosy cheeks + smile */}
        <ellipse cx="44" cy="56" rx="4.5" ry="2.5" fill="#fb7185" opacity="0.7" />
        <ellipse cx="96" cy="56" rx="4.5" ry="2.5" fill="#fb7185" opacity="0.7" />
        <path d="M60,57 Q70,66 80,57" fill="none" stroke="#1d64d8" strokeWidth="3" strokeLinecap="round" />
        {/* Keyboard base */}
        <polygon points="18,86 122,86 130,100 10,100" fill="#153d70" stroke="#f5b700" strokeWidth="2.5" strokeLinejoin="round" />
        <rect x="55" y="92" width="30" height="4" rx="2" fill="#f5b700" />
        {/* Floating code tag */}
        <g className="cartoon-sparkle s1">
          <rect x="102" y="6" width="30" height="18" rx="6" fill="#f5b700" />
          <text x="117" y="19" textAnchor="middle" fontSize="10" fontWeight="900" fill="#0b2545">&lt;/&gt;</text>
        </g>
      </svg>
    </div>
  )
}

export function CertiMedalCartoon() {
  return (
    <div className="pub-certi-buddy" aria-hidden="true">
      <svg viewBox="0 0 110 110" className="pub-cartoon-svg pub-medal-svg">
        {/* Ribbons */}
        <polygon points="34,70 24,104 42,96 48,104 54,72" fill="#1d64d8" stroke="#ffffff" strokeWidth="1.5" />
        <polygon points="76,70 86,104 68,96 62,104 56,72" fill="#2563eb" stroke="#ffffff" strokeWidth="1.5" />
        {/* Scalloped Gold Medal */}
        <circle cx="55" cy="46" r="32" fill="#f5b700" stroke="#ffffff" strokeWidth="3" />
        <circle cx="55" cy="46" r="25" fill="#fef08a" />
        {/* Happy Face on Medal */}
        <g className="cartoon-eye-blink">
          <circle cx="46" cy="41" r="3.6" fill="#0b2545" />
          <circle cx="64" cy="41" r="3.6" fill="#0b2545" />
          <circle cx="47" cy="40" r="1.2" fill="#ffffff" />
          <circle cx="65" cy="40" r="1.2" fill="#ffffff" />
        </g>
        <path d="M47,51 Q55,59 63,51" fill="none" stroke="#0b2545" strokeWidth="2.8" strokeLinecap="round" />
        {/* Floating green checkmark badge */}
        <g className="cartoon-sparkle s2">
          <circle cx="88" cy="22" r="12" fill="#22c55e" stroke="#ffffff" strokeWidth="2" />
          <path d="M83,22 L87,26 L94,18" fill="none" stroke="#ffffff" strokeWidth="2.6" strokeLinecap="round" strokeLinejoin="round" />
        </g>
      </svg>
    </div>
  )
}

export function HeroFloatingDoodles() {
  return (
    <div className="pub-hero-doodles" aria-hidden="true">
      {/* Floating Rocket Pencil */}
      <svg viewBox="0 0 80 80" className="pub-doodle d1">
        <g transform="rotate(-24 40 40)">
          <rect x="33" y="20" width="14" height="36" rx="3" fill="#f5b700" stroke="#0b2545" strokeWidth="2.5" />
          <polygon points="33,20 47,20 40,7" fill="#fef08a" stroke="#0b2545" strokeWidth="2.5" strokeLinejoin="round" />
          <polygon points="38,11 42,11 40,7" fill="#0b2545" />
          <rect x="33" y="52" width="14" height="8" rx="2" fill="#fb7185" stroke="#0b2545" strokeWidth="2" />
          <path d="M36,63 L40,73 L44,63" fill="#38bdf8" />
        </g>
      </svg>

      {/* Floating Happy Star */}
      <svg viewBox="0 0 64 64" className="pub-doodle d2">
        <polygon
          points="32,4 39,22 58,23 43,35 48,54 32,43 16,54 21,35 6,23 25,22"
          fill="#ffd84d"
          stroke="#0b2545"
          strokeWidth="2.5"
          strokeLinejoin="round"
        />
        <circle cx="27" cy="29" r="2.2" fill="#0b2545" />
        <circle cx="37" cy="29" r="2.2" fill="#0b2545" />
        <path d="M28,35 Q32,39 36,35" fill="none" stroke="#0b2545" strokeWidth="2" strokeLinecap="round" />
      </svg>

      {/* Floating Study Book */}
      <svg viewBox="0 0 72 64" className="pub-doodle d3">
        <path d="M8,16 Q24,10 36,18 Q48,10 64,16 L64,50 Q48,44 36,52 Q24,44 8,50 Z" fill="#ffffff" stroke="#1d64d8" strokeWidth="2.8" strokeLinejoin="round" />
        <line x1="36" y1="18" x2="36" y2="52" stroke="#1d64d8" strokeWidth="2.5" />
        <line x1="15" y1="26" x2="29" y2="25" stroke="#93c5fd" strokeWidth="2.5" strokeLinecap="round" />
        <line x1="43" y1="25" x2="57" y2="26" stroke="#f5b700" strokeWidth="2.5" strokeLinecap="round" />
      </svg>
    </div>
  )
}

const APP_TIPS = [
  'Tap me for a sparkle boost! ✨',
  'Admissions & fees looking great! 📊',
  'Certificates ready with QR & Key! 🎓',
  'Keep inspiring every student! 🌟',
  'You got this! High five! 🙌',
]

export function AppOwlBuddy({ onCelebrate }) {
  const [tipIdx, setTipIdx] = useState(0)
  const [cheering, setCheering] = useState(false)

  function handleCheer(event) {
    setTipIdx((prev) => (prev + 1) % APP_TIPS.length)
    setCheering(true)
    window.setTimeout(() => setCheering(false), 620)
    if (onCelebrate) {
      const rect = event.currentTarget.getBoundingClientRect()
      onCelebrate(rect.left + rect.width / 2, rect.top + rect.height / 2)
    }
  }

  return (
    <button
      type="button"
      className={`app-owl-btn ${cheering ? 'is-cheering' : ''}`}
      onClick={handleCheer}
      title="Tap Gyanu for cheer & sparkles!">
      <svg viewBox="0 0 120 120" className="pub-cartoon-svg app-owl-svg" aria-hidden="true">
        <polygon points="60,8 95,20 60,32 25,20" fill="#0b2545" stroke="#ffbe0b" strokeWidth="2.5" strokeLinejoin="round" />
        <rect x="42" y="23" width="36" height="10" rx="4" fill="#153d70" stroke="#ffbe0b" strokeWidth="2" />
        <path d="M28,66 C12,58 10,80 24,89 C31,93 34,86 34,78 Z" fill="#3a86ff" stroke="#1b1038" strokeWidth="2.5" className="cartoon-wing-left" />
        <path d="M92,66 C108,54 112,76 98,87 C90,93 86,84 86,76 Z" fill="#3a86ff" stroke="#1b1038" strokeWidth="2.5" className="cartoon-wing-right" />
        <ellipse cx="60" cy="72" rx="33" ry="34" fill="#1d64d8" stroke="#1b1038" strokeWidth="3" />
        <ellipse cx="60" cy="82" rx="21" ry="20" fill="#eff6ff" />
        <g className="cartoon-eye-blink">
          <circle cx="48" cy="54" r="12" fill="#ffffff" stroke="#ffbe0b" strokeWidth="3" />
          <circle cx="72" cy="54" r="12" fill="#ffffff" stroke="#ffbe0b" strokeWidth="3" />
          <circle cx="49" cy="54" r="5.5" fill="#1b1038" />
          <circle cx="71" cy="54" r="5.5" fill="#1b1038" />
          <circle cx="51" cy="52" r="2" fill="#ffffff" />
          <circle cx="73" cy="52" r="2" fill="#ffffff" />
        </g>
        <polygon points="56,62 64,62 60,70" fill="#ffbe0b" stroke="#1b1038" strokeWidth="1.5" strokeLinejoin="round" />
      </svg>
      <div className="app-owl-text">
        <strong>Gyanu Buddy</strong>
        <span>{APP_TIPS[tipIdx]}</span>
      </div>
    </button>
  )
}

export function LoginFloatingCartoons() {
  return (
    <div className="login-cartoon-stage" aria-hidden="true">
      {/* Cheerful Star Top-Left */}
      <svg viewBox="0 0 80 80" className="login-doodle ld1">
        <polygon
          points="40,6 49,28 73,30 55,46 60,70 40,57 20,70 25,46 7,30 31,28"
          fill="#ffbe0b"
          stroke="#1b1038"
          strokeWidth="3"
          strokeLinejoin="round"
        />
        <g className="cartoon-eye-blink">
          <circle cx="33" cy="36" r="3" fill="#1b1038" />
          <circle cx="47" cy="36" r="3" fill="#1b1038" />
        </g>
        <path d="M34,45 Q40,51 46,45" fill="none" stroke="#1b1038" strokeWidth="2.5" strokeLinecap="round" />
      </svg>

      {/* Rocket Pencil Top-Right */}
      <svg viewBox="0 0 90 90" className="login-doodle ld2">
        <g transform="rotate(-22 45 45)">
          <rect x="37" y="22" width="16" height="40" rx="4" fill="#ffbe0b" stroke="#1b1038" strokeWidth="3" />
          <polygon points="37,22 53,22 45,7" fill="#fef08a" stroke="#1b1038" strokeWidth="3" strokeLinejoin="round" />
          <polygon points="42,12 48,12 45,7" fill="#1b1038" />
          <rect x="37" y="58" width="16" height="9" rx="2" fill="#ff006e" stroke="#1b1038" strokeWidth="2.5" />
          <path d="M40,70 L45,83 L50,70" fill="#06d6a0" />
        </g>
      </svg>

      {/* Happy Laptop Buddy Bottom-Left */}
      <svg viewBox="0 0 120 100" className="login-doodle ld3">
        <rect x="20" y="16" width="80" height="54" rx="10" fill="#3a86ff" stroke="#1b1038" strokeWidth="3" />
        <rect x="27" y="23" width="66" height="40" rx="5" fill="#fffdf7" />
        <g className="cartoon-eye-blink">
          <circle cx="48" cy="40" r="4.5" fill="#1b1038" />
          <circle cx="72" cy="40" r="4.5" fill="#1b1038" />
        </g>
        <path d="M52,49 Q60,56 68,49" fill="none" stroke="#ff006e" strokeWidth="2.8" strokeLinecap="round" />
        <polygon points="12,73 108,73 114,86 6,86" fill="#06d6a0" stroke="#1b1038" strokeWidth="3" strokeLinejoin="round" />
      </svg>

      {/* Graduation Cap Bottom-Right */}
      <svg viewBox="0 0 100 80" className="login-doodle ld4">
        <polygon points="50,12 90,28 50,44 10,28" fill="#06d6a0" stroke="#1b1038" strokeWidth="3" strokeLinejoin="round" />
        <rect x="28" y="32" width="44" height="14" rx="5" fill="#3a86ff" stroke="#1b1038" strokeWidth="2.5" />
        <path d="M84,30 L88,52" stroke="#ffbe0b" strokeWidth="3.5" strokeLinecap="round" />
        <circle cx="88" cy="55" r="5" fill="#ff006e" stroke="#1b1038" strokeWidth="2" />
      </svg>
    </div>
  )
}
