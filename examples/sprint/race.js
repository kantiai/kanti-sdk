const $ = id => document.getElementById(id)
const seed = 0x5eed1234
const finish = 9.808
const download = "https://github.com/kantiai/kanti-sdk/releases/download/sprint-v1/sprint.html"
const fields = lines.map((text, i) => {
  const node = document.createElement("div")
  node.className = "line"
  node.innerHTML = '<span class="num"></span><p></p><div class="sound"><canvas></canvas></div><span class="duration"></span>'
  node.querySelector(".num").textContent = "0" + (i + 1)
  node.querySelector("p").textContent = text
  const size = rows[i][1]
  node.querySelector(".duration").textContent = (size / sampleRate).toFixed(3) + " s"
  $("tracks").append(node)
  return {node, canvas: node.querySelector("canvas"), data: new Int16Array(size), used: 0}
})
const head = document.createElement("i")
head.id = "head"
let audio, playing, job, result, target, epoch = 0

function checksum(pcm, hash = 2166136261) {
  for (const v of pcm) {
    hash = Math.imul(hash ^ (v & 255), 16777619)
    hash = Math.imul(hash ^ ((v >> 8) & 255), 16777619)
  }
  return hash >>> 0
}

function format(s) {
  return s.toFixed(9).replace(/(\.\d{3}.*?)0+$/, "$1")
}

function challenge(seconds) {
  return "sprint-v1 browser " + format(seconds) + " s " + download
}

function parseTarget(value) {
  if (value.length > 200 || /[\r\n]/.test(value)) return null
  const match = /^(sprint-v1 browser )?((?:0|[1-9]\d{0,3})(?:\.\d{1,9})?)(?: ?s)?(.*)$/.exec(value.trim())
  if (!match) return null
  const [, prefix, number, suffix] = match
  if (prefix ? value.trim() !== prefix + number + " s " + download : suffix) return null
  const s = Number(number)
  return s > 0 && s <= 3600 ? s : null
}

// Use the actual interval. Rounding for presentation must never break a tie.
function compare(seconds, goal, tick) {
  return Math.abs(seconds - goal) < tick ? 0 : Math.sign(seconds - goal)
}

async function clockTick() {
  let before = performance.now(), step = Infinity, changes = 0
  for (let i = 0; i < 100000 && changes < 5; i++) {
    // Coarse clocks may not tick during a short synchronous probe.
    if (i > 0 && i % 5000 === 0 && !changes) await new Promise(resolve => setTimeout(resolve, 1))
    const now = performance.now()
    if (now < before || !Number.isFinite(now)) throw Error("The clock failed.")
    if (now > before) {
      step = Math.min(step, now - before)
      changes++
      before = now
    }
  }
  if (!changes) throw Error("The clock did not advance.")
  return step / 1000
}

function meter(seconds) {
  const scale = Math.max(finish, seconds, target || 0)
  const x = s => (100 * s / scale) + "%"
  $("finish").style.left = x(finish)
  $("bar").style.width = x(seconds)
  $("marker").hidden = $("target").hidden = !target
  $("clear").hidden = !target
  if (target) {
    $("target").style.left = x(target)
    $("marker").textContent = "Supplied target · " + format(target) + " s"
  }
  if (!result) {
    $("time").textContent = seconds.toFixed(3) + " s"
    return
  }
  const verdict = compare(seconds, target || finish, result.tick)
  $("verdict").textContent = verdict === 0 ? "Tie" :
    verdict < 0 ? (target ? "You beat the target" : "You beat the clock") :
    (target ? "The target won" : "The voice won")
}

function draw({canvas, data, used}) {
  const w = canvas.clientWidth, h = canvas.clientHeight, d = devicePixelRatio
  canvas.width = Math.round(w * d)
  canvas.height = Math.round(h * d)
  const ctx = canvas.getContext("2d")
  ctx.scale(d, d)
  for (let x = 0; x < w; x += 4) {
    const start = Math.floor(data.length * x / w)
    const end = Math.min(used, Math.floor(data.length * (x + 4) / w))
    let peak = 0
    for (let j = start; j < end; j++) peak = Math.max(peak, Math.abs(data[j]))
    const height = Math.max(2, h * Math.sqrt(peak / 32768))
    ctx.fillStyle = start < used ? "#34d399" : "#536178"
    ctx.fillRect(x, (h - height) / 2, 2, height)
  }
}

function cursor(pos) {
  for (const f of fields) {
    const active = pos >= 0 && pos < f.data.length
    f.node.classList.toggle("active", active)
    if (active) {
      f.canvas.parentNode.append(head)
      head.style.left = (100 * pos / f.data.length) + "%"
    }
    pos -= f.data.length
  }
}

const smile = $("mouth").getAttribute("d")
const reducedMotion = matchMedia("(prefers-reduced-motion: reduce)")
function speakFrame(channel, pos) {
  if (reducedMotion.matches) return
  // Average the energy in the next 25 ms of the playing buffer.
  let energy = 0
  for (let i = pos; i < Math.min(pos + 600, channel.length); i++) energy += channel[i] ** 2
  const gap = Math.min(10, Math.round(Math.sqrt(energy / 600) * 72))
  $("mouth").setAttribute("d", gap < 2 ? smile : "M49 54h18v" + gap + "H49Z")
}

function stopAudio() {
  if (playing) {
    playing.onended = null
    playing.stop()
    playing.disconnect()
    playing = null
  }
  $("mouth").setAttribute("d", smile)
  head.remove()
  cursor(-1)
  $("play").className = ""
  $("play").textContent = "Replay"
  $("position").hidden = true
}

function play() {
  stopAudio()
  const source = audio.createBufferSource()
  const buffer = audio.createBuffer(1, 235392, sampleRate)
  const channel = buffer.getChannelData(0)
  let offset = 0
  for (const {data} of fields) for (const v of data) channel[offset++] = v / 32768
  source.buffer = buffer
  source.connect(audio.destination)
  source.onended = () => {
    if (playing !== source) return
    playing = null
    source.disconnect()
    stopAudio()
  }
  const start = audio.currentTime
  source.start()
  playing = source
  $("play").hidden = $("position").hidden = false
  $("play").className = "stop"
  $("play").textContent = "Stop"
  function frame() {
    if (source !== playing) return
    const pos = Math.min(buffer.length - 1, Math.max(0, Math.floor((audio.currentTime - start) * sampleRate)))
    cursor(pos)
    speakFrame(channel, pos)
    $("position").textContent = (pos / sampleRate).toFixed(2) + " s"
    requestAnimationFrame(frame)
  }
  frame()
}

async function unlock() {
  if (!audio || audio.state === "closed") audio = new (window.AudioContext || window.webkitAudioContext)()
  let timer
  try {
    await Promise.race([audio.resume(), new Promise((_, reject) => {
      timer = setTimeout(() => reject(Error("Enable audio and try again.")), 4000)
    })])
    if (audio.state !== "running") throw Error("Enable audio and try again.")
  } finally { clearTimeout(timer) }
}

// The SDK sends the same sample blocks on either path. Some file origins
// disallow a blob worker. Only switch paths before the warm-up.
function openVoice(session) {
  let port
  try {
    // WebKit can construct a file worker but cannot read its blob stream.
    if (location.protocol === "file:" && /AppleWebKit/.test(navigator.userAgent) &&
        !/Chrome|Chromium/.test(navigator.userAgent)) throw Error("Use local WebKit audio.")
    const src = new Blob([run.toString(), "\n", workerTail], {type: "text/javascript"})
    session.url = URL.createObjectURL(src)
    port = new Worker(session.url)
  } catch (error) {
    if (location.protocol !== "file:") throw error
    session.local = true
    port = {terminate() {}}
    const loaded = new Promise((resolve, reject) =>
      run(resolve, data => port.onmessage({data})).catch(reject))
    port.postMessage = msg => loaded.then(fn => fn(msg)).catch(e => port.onerror(e))
  }
  session.port = port
  return create(() => port)
}

function closeVoice(session) {
  if (!session) return
  clearInterval(session.timer)
  session.port?.terminate()
  if (session.url) URL.revokeObjectURL(session.url)
}

function reset() {
  epoch++
  closeVoice(job)
  job = result = null
  stopAudio()
  $("label").textContent = "Race"
  $("stage").classList.remove("complete")
  $("splits").hidden = $("share").hidden = $("copytext").hidden = $("outcome").hidden = $("play").hidden = true
  $("dial").hidden = false
  $("copytext").value = $("outcome").textContent = $("error").textContent = $("verdict").textContent = ""
  $("copy").textContent = "Copy challenge"
  $("notice").textContent = "Ready to race"
  for (const f of fields) {
    f.painted = f.used = 0
    draw(f)
  }
  meter(0)
}

// A blocking run cannot repaint during synthesis. Show the result first,
// then highlight each recorded finish at its original offset.
function replaySplits(record) {
  const list = $("splits")
  list.hidden = false
  list.textContent = "Replay · "
  const marks = record.splits.map((seconds, i) => {
    const mark = document.createElement("span")
    mark.textContent = format(seconds) + " s"
    if (i) list.append(" / ")
    list.append(mark)
    return mark
  })
  const start = performance.now()
  let next = 0
  function frame() {
    if (result !== record) return
    const elapsed = (performance.now() - start) / 1000
    while (next < marks.length && elapsed >= record.splits[next]) marks[next++].className = "done"
    if (next < marks.length && playing) requestAnimationFrame(frame)
  }
  requestAnimationFrame(frame)
}

function show(session, seconds, tick) {
  closeVoice(session)
  job = null
  result = {seconds, tick, splits: session.splits, local: session.local}
  $("label").textContent = "Race again"
  $("stage").classList.add("complete")
  $("dial").hidden = true
  $("outcome").hidden = $("share").hidden = false
  const duration = document.createElement("strong")
  duration.textContent = format(seconds) + " seconds"
  $("outcome").append("Made 9.808 seconds of speech in ", duration)
  $("notice").textContent = ""
  if (session.local) replaySplits(result)
  $("copytext").value = challenge(seconds)
  meter(seconds)
  fields.forEach(draw)
  play()
}

async function race() {
  const cancel = !!job
  reset()
  if (cancel) {
    $("notice").textContent = "Stopped"
    return
  }
  const session = job = {splits: [], local: false}
  $("label").textContent = "Stop"
  $("notice").textContent = "Warming up"
  try {
    await unlock()
    if (session !== job) return
    const voice = openVoice(session)
    // A silent worker can disappear without an error event. A slow worker
    // that keeps delivering samples can still finish and lose the race.
    let received = false
    session.timer = setInterval(() => {
      if (received) {
        received = false
        return
      }
      if (session !== job) return
      reset()
      $("error").textContent = "The voice stopped responding. Try again."
    }, 60000)
    const warm = await voice.say("Hello, I am Kanti.", seed)
    if (session !== job) return
    if (!warm.length) throw Error("The warm-up failed.")
    const tick = await clockTick()
    if (session !== job) return
    $("notice").textContent = "Making speech"
    const start = performance.now()
    function progress() {
      if (session !== job) return
      meter((performance.now() - start) / 1000)
      for (const f of fields) {
        if (f.used !== f.painted) {
          draw(f)
          f.painted = f.used
        }
      }
      requestAnimationFrame(progress)
    }
    if (!session.local) requestAnimationFrame(progress)
    for (const [i, f] of fields.entries()) {
      let hash = 2166136261
      await voice.stream(lines[i], block => {
        if (job !== session) return
        if (!(block instanceof Int16Array)) throw Error("Invalid audio block.")
        received = true
        f.data.set(block, f.used)
        f.used += block.length
        hash = checksum(block, hash)
      }, seed)
      if (session !== job) return
      const elapsed = (performance.now() - start) / 1000
      if (!Number.isFinite(elapsed) || elapsed < (session.splits.at(-1) || 0)) throw Error("The clock failed.")
      if (f.used !== rows[i][1] || hash !== rows[i][2]) throw Error("Line " + (i+1) + " did not match the reference.")
      session.splits.push(elapsed)
    }
    const seconds = session.splits[2]
    if (seconds <= 0) throw Error("The clock did not advance.")
    show(session, seconds, tick)
  } catch (error) {
    if (job !== session && result?.splits !== session.splits) return
    reset()
    $("error").textContent = error.message + " No result."
  }
}

$("race").onclick = race
$("play").onclick = async () => {
  if (playing) return stopAudio()
  const id = ++epoch
  try {
    await unlock()
    if (id === epoch && result) play()
  } catch (error) { if (id === epoch) $("error").textContent = error.message }
}
$("input").onpaste = e => {
  const text = e.clipboardData?.getData("text/plain")
  if (text && /[\r\n]/.test(text)) {
    e.preventDefault()
    $("input").value = ""
    $("compare").requestSubmit()
  }
}
$("compare").onsubmit = e => {
  e.preventDefault()
  target = parseTarget($("input").value)
  $("error").textContent = target ? "" : "Paste a sprint-v1 browser challenge or a time above 0 and up to 3600 seconds."
  meter(result?.seconds || 0)
}
$("clear").onclick = () => {
  $("input").value = $("error").textContent = ""
  target = null
  meter(result?.seconds || 0)
}
$("copy").onclick = async () => {
  const current = result
  if (!current) return
  try {
    await navigator.clipboard.writeText(challenge(current.seconds))
    if (result === current) $("copy").textContent = "Copied"
  } catch {
    if (result !== current) return
    $("copytext").hidden = false
    $("copytext").select()
  }
}
for (const [button, id] of [["source", "code"], ["about", "info"]]) {
  $(button).onclick = () => $(id).showModal()
  $(id).querySelector("button").onclick = () => $(id).close()
}
window.addEventListener("resize", () => fields.forEach(draw))
reset()
