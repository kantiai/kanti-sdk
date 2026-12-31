import {stream, sampleRate, KantiError, setWorkerURL, workerSource} from "kanti-tts/browser"
export {say, stream, wav, sampleRate, KantiError} from "kanti-tts/browser"

// The voice in use. The rest of this file only plays the samples it makes.
const voice = stream

// Without an origin (a page opened from the disk, a sandboxed frame) browsers refuse a blob worker.
if (globalThis.origin === "null") setWorkerURL("data:text/javascript," + encodeURIComponent(workerSource))

const QUIET = 16     // of 32768: nobody hears this
const PAUSE = 1200   // samples, 50 ms
const AHEAD = 20     // seconds of sound to keep ready

let own
function sharedContext() {
  const Audio = globalThis.AudioContext || globalThis.webkitAudioContext
  if (!Audio) throw new KantiError("AUDIO", "This browser has no Web Audio.")
  if (!own || own.state === "closed") own = new Audio()
  return own
}

async function unlock(context) {
  if (context.state === "running") return
  // A page nobody has touched yet may still be allowed to play, so ask, but do not wait long.
  const wait = globalThis.navigator?.userActivation?.hasBeenActive === false ? 300 : 3000
  let timer
  try {
    await Promise.race([context.resume(), new Promise((_, reject) => {
      timer = setTimeout(() => reject(new KantiError("GESTURE", "Browsers play sound only after a click, a tap or a key press.")), wait)
    })])
  } finally { clearTimeout(timer) }
}

// Hands on a piece at each pause. A long text starts after its first sentence, and no cut can be heard.
function pieces(emit) {
  let parts = [], length = 0, quiet = 0, spoken = false
  function take(part) {
    if (part.length) { parts.push(part); length += part.length }
  }
  function flush() {
    if (!length) return
    const piece = new Float32Array(length)
    let i = 0
    for (const part of parts) for (const sample of part) piece[i++] = sample / 32768
    parts = []
    length = 0
    spoken = false
    emit(piece)
  }
  function push(part) {
    let from = 0
    for (let i = 0; i < part.length; i++) {
      if (Math.abs(part[i]) > QUIET) { quiet = 0; spoken = true }
      else if (++quiet === PAUSE && spoken) {
        take(part.subarray(from, i + 1))
        from = i + 1
        flush()
      }
    }
    take(part.subarray(from))
  }
  return {push, flush}
}

export function createVoice({onSpeaking, onLevel, output} = {}) {
  let job

  function level() {
    if (!job) return 0
    const {context, playing} = job
    const now = context.currentTime - (context.outputLatency || 0)
    const piece = playing.find(p => now >= p.at && now < p.at + p.samples.length / sampleRate)
    if (!piece) return 0
    const from = Math.floor((now - piece.at) * sampleRate)
    const part = piece.samples.subarray(from, from + 480)
    let sum = 0
    for (const sample of part) sum += sample * sample
    return Math.min(1, 6 * Math.sqrt(sum / 480))
  }

  function end(ended, finished, error) {
    if (job !== ended) return
    job = null
    cancelAnimationFrame(ended.frame)
    for (const {node} of ended.playing) {
      node.onended = null
      node.stop()
      node.disconnect()
    }
    onLevel?.(0)
    onSpeaking?.(false)
    if (error) ended.reject(error)
    else ended.resolve(finished)
  }

  function stop() { if (job) end(job, false) }

  function speak(text, seed) {
    stop()
    return new Promise((resolve, reject) => {
      const mine = job = {resolve, reject, playing: [], at: 0, made: false}
      onSpeaking?.(true)
      run(mine, text, seed).catch(error => end(mine, false, error))
    })
  }

  async function run(mine, text, seed) {
    const context = mine.context = output?.context ?? sharedContext()
    // Before anything else, while the click still counts.
    await unlock(context)
    if (job !== mine) return

    function done() { if (mine.made && !mine.playing.length) end(mine, true) }
    const {push, flush} = pieces(samples => {
      const buffer = context.createBuffer(1, samples.length, sampleRate)
      buffer.copyToChannel(samples, 0)
      const node = context.createBufferSource()
      node.buffer = buffer
      node.connect(output ?? context.destination)
      const piece = {node, samples, at: Math.max(mine.at, context.currentTime + 0.01)}
      mine.at = piece.at + samples.length / sampleRate
      mine.playing.push(piece)
      node.onended = () => {
        node.disconnect()
        mine.playing.splice(mine.playing.indexOf(piece), 1)
        done()
      }
      node.start(piece.at)
    })
    if (onLevel) {
      const tick = () => {
        onLevel(level())
        if (job === mine) mine.frame = requestAnimationFrame(tick)
      }
      mine.frame = requestAnimationFrame(tick)
    }
    // Paragraph by paragraph, so that a long article never fills the memory.
    const paragraphs = typeof text === "string" ? text.split(/\n\s*\n/).filter(p => p.trim()) : []
    let failed
    for (const paragraph of paragraphs.length ? paragraphs : [text]) {
      while (job === mine && mine.at - context.currentTime > AHEAD) await new Promise(ok => setTimeout(ok, 200))
      if (job !== mine) return
      try {
        await voice(paragraph, part => {
          // An error here also ends the work on the rest of a stopped line.
          if (job !== mine) throw new Error("Stopped.")
          push(part)
        }, seed)
      } catch (error) {
        // A line of stars or a paragraph in another alphabet has no English in it. Read on.
        if (error.code !== "SYNTHESIS") throw error
        failed = error
      }
      if (job !== mine) return
      flush()
    }
    if (failed && !mine.at) throw failed
    mine.made = true
    done()
  }

  return {
    speak,
    stop,
    async toggle(text, seed) {
      if (!job) return speak(text, seed)
      stop()
      return false
    },
    get speaking() { return !!job },
    get level() { return level() }
  }
}

const BLOCKS = "h1,h2,h3,h4,h5,h6,p,li,dt,dd,blockquote,figcaption,td,th"
const SKIP = "script,style,template,pre,nav,button,select,textarea,[hidden],[aria-hidden=true],[data-kanti-skip]"

export function textOf(element) {
  const blocks = [...element.querySelectorAll(BLOCKS)]
  return (blocks.length ? blocks : [element]).filter(b => !b.closest(SKIP)).map(block => {
    const copy = block.cloneNode(true)
    // A list inside a list item is a block of its own.
    for (const part of copy.querySelectorAll(SKIP + "," + BLOCKS)) part.remove()
    const text = copy.textContent.replace(/\s+/g, " ").trim()
    // A heading has no full stop. Without one the voice would run on into the next line.
    return text && !/[.!?:;,"')\]]$/.test(text) ? text + "." : text
  }).filter(Boolean).join("\n\n")
}
