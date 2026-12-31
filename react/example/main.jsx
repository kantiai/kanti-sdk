import React, {useRef, useState} from "react"
import {createRoot} from "react-dom/client"
import {KantiSay, useKanti} from "kanti-tts-react"

function Face() {
  const mouth = useRef(null)
  const {toggle, speaking, error} = useKanti({
    onLevel: level => mouth.current?.setAttribute("ry", 2 + 14 * level)
  })
  return <p>
    <svg width="120" height="120" viewBox="0 0 120 120">
      <circle cx="60" cy="60" r="56" fill="#ffd166" />
      <circle cx="42" cy="48" r="6" /><circle cx="78" cy="48" r="6" />
      <ellipse ref={mouth} cx="60" cy="80" rx="16" ry="2" />
    </svg>
    <button onClick={() => toggle("My mouth moves with the sound.")}>{speaking ? "Stop" : "Talk"}</button>
    <output>{error?.message}</output>
  </p>
}

function Reader() {
  const [text, setText] = useState("Hello there.")
  const [shown, setShown] = useState(true)
  return <>
    <label>Text <input value={text} onChange={e => setText(e.target.value)} /></label>
    {shown && <KantiSay className="say" text={text}>Speak</KantiSay>}
    <button className="remove" onClick={() => setShown(false)}>Remove</button>
    <Face />
  </>
}
createRoot(document.querySelector("main")).render(<React.StrictMode><Reader /></React.StrictMode>)
