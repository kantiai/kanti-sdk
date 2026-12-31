"use client"
import {createElement, useCallback, useEffect, useMemo, useRef, useState} from "react"
import {createVoice} from "kanti-tts-player"
export {textOf} from "kanti-tts-player"

export function useKanti(options) {
  const latest = useRef(options)
  useEffect(() => { latest.current = options })

  const [speaking, setSpeaking] = useState(false)
  const [error, setError] = useState(null)
  const [voice] = useState(() => createVoice({
    onSpeaking: setSpeaking,
    onLevel: level => latest.current?.onLevel?.(level)
  }))
  useEffect(() => () => voice.stop(), [voice])

  const speak = useCallback(async (text, seed) => {
    setError(null)
    try { return await voice.speak(text, seed) }
    catch (error) { setError(error); return false }
  }, [voice])
  const toggle = useCallback(async (text, seed) => {
    if (!voice.speaking) return speak(text, seed)
    voice.stop()
    return false
  }, [voice, speak])

  return useMemo(() => ({speak, stop: voice.stop, toggle, speaking, error}), [speak, voice, toggle, speaking, error])
}

export function KantiSay({text, seed, children, stopLabel = "Stop", onEnd, onError, onLevel, onClick, ...rest}) {
  const {toggle, speaking, error} = useKanti({onLevel})
  const failed = useRef(onError)
  useEffect(() => { failed.current = onError })
  useEffect(() => { if (error) (failed.current ?? console.error)(error) }, [error])

  async function click(event) {
    onClick?.(event)
    if (event.defaultPrevented) return
    const line = typeof text === "function" ? text() : text
    if (await toggle(line, seed)) onEnd?.()
  }
  return createElement("button", {type: "button", "data-speaking": speaking || undefined, ...rest, onClick: click},
    typeof children === "function" ? children(speaking) : speaking ? stopLabel : children ?? "Listen")
}
