// Opens a built page in headless Chromium and listens to it.
// The page needs an <input>, a speaking <button class="say"> and a <button class="remove"> that takes the voice away.
import {chromium} from "playwright"
import {createServer} from "node:http"
import {readFileSync} from "node:fs"
import assert from "node:assert/strict"
import {serve} from "../../test/web.mjs"

const fixture = name => readFileSync(new URL("../../test/" + name + ".txt", import.meta.url), "utf8").trim().split(/\r?\n/)
const LONG = "This is the first sentence. " + "Here comes one more, so that the text takes a while. ".repeat(6)

export async function open(target) {
  if (typeof target === "string" && target.startsWith("http")) return {url: target, close() {}}
  const handler = typeof target === "string" ? serve(target) : target
  const server = createServer(handler)
  await new Promise(done => server.listen(0, "127.0.0.1", done))
  return {url: `http://127.0.0.1:${server.address().port}/`, close() { server.closeAllConnections(); server.close() }}
}

export async function listen(target, {html, remove = true, texts = true, lines50 = texts, setup, engine = chromium, path = "", ignore, shot, args = []} = {}) {
  const site = await open(target)
  const url = site.url + path
  let browser
  try {
    if (html) {
      const page = await (await fetch(url)).text()
      assert.match(page, html)
      console.log("server HTML holds the button")
    }
    browser = await engine.launch({headless: true, args: engine === chromium ? ["--mute-audio", ...args] : []})
    const page = await browser.newPage()
    const errors = []
    page.on("pageerror", e => { if (!ignore?.test(e.message)) errors.push(e.message) })
    page.on("console", e => { if (["error", "warning"].includes(e.type()) && !ignore?.test(e.text())) errors.push(e.text()) })
    await page.addInitScript(() => {
      const start = AudioBufferSourceNode.prototype.start
      const connect = AudioNode.prototype.connect
      const fresh = () => window.heard = {hash: 2166136261, length: 0, rate: 0, pieces: 0, at: 0}
      window.fresh = fresh
      window.quick = false
      fresh()
      AudioBufferSourceNode.prototype.start = function (...args) {
        const data = this.buffer.getChannelData(0), heard = window.heard
        let hash = heard.hash
        for (const f of data) {
          const v = f * 32768
          hash = Math.imul(hash ^ (v & 255), 16777619)
          hash = Math.imul(hash ^ ((v >> 8) & 255), 16777619)
        }
        heard.hash = hash >>> 0
        heard.length += data.length
        heard.rate = this.buffer.sampleRate
        heard.at ||= performance.now()
        heard.pieces++
        start.apply(this, args)
        if (window.quick) this.stop(this.context.currentTime + 0.03)
      }
      // A tap on the speakers: what arrives there is what a person hears.
      AudioNode.prototype.connect = function (to, ...rest) {
        if (to instanceof AudioDestinationNode && !(this instanceof AnalyserNode)) {
          const tap = to.context.tap ??= new AnalyserNode(to.context, {fftSize: 2048})
          connect.call(this, tap)
        }
        return connect.call(this, to, ...rest)
      }
      window.loud = ctx => {
        const data = new Float32Array(2048)
        window.tapped?.getFloatTimeDomainData(data)
        return Math.max(...data.map(Math.abs))
      }
      const make = Object.getOwnPropertyDescriptor(BaseAudioContext.prototype, "destination")
      Object.defineProperty(BaseAudioContext.prototype, "destination", {get() {
        const to = make.get.call(this)
        if (!(this instanceof OfflineAudioContext)) window.tapped = this.tap ??= new AnalyserNode(this, {fftSize: 2048})
        return to
      }})
    })
    await page.goto(url, {waitUntil: "networkidle"})
    if (setup) await setup(page)
    const say = page.locator(".say").first(), input = page.locator("input").first()
    const idle = await say.innerText()
    const loud = () => page.evaluate(() => window.loud())

    // 1. A click is heard, and the button turns back when the line is over.
    if (texts) await input.fill("Good morning. This is a test of the sound.")
    await say.click()
    await page.waitForFunction(() => window.loud() > 0.05, null, {timeout: 10000})
    const busy = await say.innerText()
    assert.notEqual(busy, idle, "the button shows that it speaks")
    if (shot) await page.screenshot({path: shot})
    await page.waitForFunction(t => document.querySelector(".say").innerText === t, idle, {timeout: 15000})
    assert.equal(await page.evaluate(() => window.heard.rate), 24000)
    console.log("a click is heard, and the button turns back at the end")

    // 2. A second click stops it.
    if (texts) await input.fill(LONG)
    await page.evaluate(() => window.fresh())
    const clicked = await page.evaluate(() => performance.now())
    await say.click()
    await page.waitForFunction(() => window.loud() > 0.05, null, {timeout: 10000})
    const wait = await page.evaluate(t => window.heard.at - t, clicked)
    await say.click()
    await page.waitForTimeout(150)
    assert((await loud()) < 0.001, "silence after stop")
    assert.equal(await say.innerText(), idle)
    console.log(`a second click stops it (a ${LONG.length} letter text began after ${Math.round(wait)} ms)`)

    // 3. All 50 reference sentences, sample for sample.
    if (lines50) {
      const lines = fixture("sentences"), expected = fixture("expected")
      assert.equal(lines.length, 50)
      await page.evaluate(() => { window.quick = true })
      for (const [i, text] of lines.entries()) {
        await input.fill(text)
        await page.evaluate(() => window.fresh())
        await say.click()
        await page.waitForFunction(t => window.heard.pieces && document.querySelector(".say").innerText === t, idle, {timeout: 10000})
        const {length, hash} = await page.evaluate(() => window.heard)
        assert.equal([i + 1, length, hash].join(" "), expected[i])
      }
      await page.evaluate(() => { window.quick = false })
      console.log("50/50 sentences equal the reference")
    }

    // 4. Taking the part off the page stops the voice.
    if (remove) {
      if (texts) await input.fill(LONG)
      await page.evaluate(() => window.fresh())
      await say.click()
      await page.waitForFunction(() => window.loud() > 0.05, null, {timeout: 10000})
      await page.locator(".remove").click()
      await page.waitForTimeout(150)
      assert((await loud()) < 0.001, "silence after removal")
      const pieces = await page.evaluate(() => window.heard.pieces)
      await page.waitForTimeout(700)
      assert.equal(await page.evaluate(() => window.heard.pieces), pieces, "no later piece starts")
      console.log("the voice stops when its part leaves the page")
    }
    assert.deepEqual(errors, [])
    console.log("no errors and no warnings in the console")
  } finally {
    await browser?.close()
    site.close()
  }
}
