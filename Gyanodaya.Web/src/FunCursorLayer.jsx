import { useEffect, useRef } from 'react'
import { triggerBurstAt } from './funCursorUtils.js'

export default function FunCursorLayer({ enabled, fxLayerRef }) {
  const dotRef = useRef(null)
  const ringRef = useRef(null)

  useEffect(() => {
    if (!enabled) return

    const pos = { x: -120, y: -120, rx: -120, ry: -120, visible: false }
    let rafId = 0
    let lastTrailAt = 0

    function setVariant(target) {
      const ring = ringRef.current
      const dot = dotRef.current
      if (!ring || !dot || !(target instanceof Element)) return
      const isInteractive = Boolean(
        target.closest(
          'button, a, [role="button"], label[for], .pub-cat-box, .pub-highlight-tile, .pub-course-card, .quick-tile, .chip, .action-btn, .app-owl-btn',
        ),
      )
      const isInput = Boolean(target.closest('input, textarea, select'))
      ring.classList.toggle('is-hover', isInteractive)
      dot.classList.toggle('is-hover', isInteractive)
      ring.classList.toggle('is-input', isInput)
      dot.classList.toggle('is-input', isInput)
    }

    function spawnTrailDot(x, y) {
      const layer = fxLayerRef.current
      if (!layer) return
      const dot = document.createElement('span')
      dot.className = 'pub-trail-spark'
      dot.style.left = `${x}px`
      dot.style.top = `${y}px`
      dot.style.background = Math.random() > 0.45 ? '#f5b700' : '#38bdf8'
      layer.appendChild(dot)
      window.setTimeout(() => dot.remove(), 460)
    }

    function onPointerMove(event) {
      pos.x = event.clientX
      pos.y = event.clientY
      if (!pos.visible) {
        pos.rx = pos.x
        pos.ry = pos.y
        pos.visible = true
      }
      if (dotRef.current) {
        dotRef.current.style.opacity = '1'
        dotRef.current.style.transform = `translate3d(${pos.x}px, ${pos.y}px, 0) translate(-50%, -50%)`
      }
      if (ringRef.current) {
        ringRef.current.style.opacity = '1'
      }
      setVariant(event.target)

      const now = performance.now()
      if (now - lastTrailAt > 42) {
        lastTrailAt = now
        spawnTrailDot(pos.x, pos.y)
      }
    }

    function onPointerDown(event) {
      ringRef.current?.classList.add('is-pressed')
      dotRef.current?.classList.add('is-pressed')
      triggerBurstAt(fxLayerRef.current, event.clientX, event.clientY, 7)
    }

    function onPointerUp() {
      ringRef.current?.classList.remove('is-pressed')
      dotRef.current?.classList.remove('is-pressed')
    }

    function onPointerLeave() {
      pos.visible = false
      if (dotRef.current) dotRef.current.style.opacity = '0'
      if (ringRef.current) ringRef.current.style.opacity = '0'
    }

    function tick() {
      pos.rx += (pos.x - pos.rx) * 0.19
      pos.ry += (pos.y - pos.ry) * 0.19
      if (ringRef.current && pos.visible) {
        ringRef.current.style.transform = `translate3d(${pos.rx}px, ${pos.ry}px, 0) translate(-50%, -50%)`
      }
      rafId = window.requestAnimationFrame(tick)
    }

    window.addEventListener('pointermove', onPointerMove, { passive: true })
    window.addEventListener('pointerdown', onPointerDown, { passive: true })
    window.addEventListener('pointerup', onPointerUp, { passive: true })
    document.addEventListener('mouseleave', onPointerLeave)
    rafId = window.requestAnimationFrame(tick)

    return () => {
      window.removeEventListener('pointermove', onPointerMove)
      window.removeEventListener('pointerdown', onPointerDown)
      window.removeEventListener('pointerup', onPointerUp)
      document.removeEventListener('mouseleave', onPointerLeave)
      window.cancelAnimationFrame(rafId)
    }
  }, [enabled, fxLayerRef])

  return (
    <>
      <div className="pub-fx-layer" ref={fxLayerRef} aria-hidden="true" />
      {enabled && (
        <>
          <div className="pub-cursor-ring" ref={ringRef} aria-hidden="true">
            <span className="pub-cursor-ring-visual" />
          </div>
          <div className="pub-cursor-dot" ref={dotRef} aria-hidden="true">
            <span className="pub-cursor-star">✦</span>
          </div>
        </>
      )}
    </>
  )
}
