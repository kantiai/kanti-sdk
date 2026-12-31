"use client"

import { useRef, type ReactNode } from "react"
import { textOf, useKanti } from "kanti-tts-react"

// The story comes from the server as children. Only the button and the face run in the browser.
export function Listen({ children }: { children: ReactNode }) {
  const article = useRef<HTMLElement>(null)
  const mouth = useRef<SVGEllipseElement>(null)
  const { toggle, speaking, error } = useKanti({
    onLevel: level => mouth.current?.setAttribute("ry", String(2 + 12 * level))
  })

  return (
    <>
      <div className="player">
        <svg viewBox="0 0 120 120" width="72" height="72" aria-hidden="true">
          <circle cx="60" cy="60" r="56" fill="#ffd166" />
          <circle cx="42" cy="48" r="6" fill="#101827" />
          <circle cx="78" cy="48" r="6" fill="#101827" />
          <ellipse ref={mouth} cx="60" cy="80" rx="16" ry="2" fill="#101827" />
        </svg>
        <button type="button" onClick={() => article.current && toggle(textOf(article.current))}>
          {speaking ? "Stop" : "Listen to this story"}
        </button>
        <output aria-live="polite">{error?.message}</output>
      </div>
      <article ref={article}>{children}</article>
    </>
  )
}
