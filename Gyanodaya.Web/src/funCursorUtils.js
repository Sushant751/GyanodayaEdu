import { useEffect, useState } from 'react'

const CONFETTI_COLORS = ['#f5b700', '#1d64d8', '#38bdf8', '#fb7185', '#4ade80']

export function useCursorCapable() {
  const [capable, setCapable] = useState(() => {
    if (typeof window === 'undefined' || !window.matchMedia) return false
    return (
      window.matchMedia('(pointer: fine)').matches &&
      !window.matchMedia('(prefers-reduced-motion: reduce)').matches
    )
  })

  useEffect(() => {
    if (!window.matchMedia) return
    const fineMq = window.matchMedia('(pointer: fine)')
    const motionMq = window.matchMedia('(prefers-reduced-motion: reduce)')
    const update = () => setCapable(fineMq.matches && !motionMq.matches)
    fineMq.addEventListener('change', update)
    motionMq.addEventListener('change', update)
    return () => {
      fineMq.removeEventListener('change', update)
      motionMq.removeEventListener('change', update)
    }
  }, [])

  return capable
}

export function triggerBurstAt(layerEl, clientX, clientY, count = 10) {
  if (!layerEl) return
  for (let i = 0; i < count; i++) {
    const particle = document.createElement('span')
    const angle = (Math.PI * 2 * i) / count + (Math.random() - 0.5) * 0.4
    const dist = 28 + Math.random() * 44
    const dx = Math.cos(angle) * dist
    const dy = Math.sin(angle) * dist
    const size = 6 + Math.random() * 6
    particle.className = 'pub-burst-star'
    particle.style.left = `${clientX}px`
    particle.style.top = `${clientY}px`
    particle.style.width = `${size}px`
    particle.style.height = `${size}px`
    particle.style.background = CONFETTI_COLORS[i % CONFETTI_COLORS.length]
    particle.style.setProperty('--bx', `${dx.toFixed(1)}px`)
    particle.style.setProperty('--by', `${dy.toFixed(1)}px`)
    layerEl.appendChild(particle)
    window.setTimeout(() => particle.remove(), 680)
  }
}
