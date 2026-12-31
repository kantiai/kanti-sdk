// The page of the example in WebKit: every button sends the right call. The Rust side: cargo test in .. and in ../example/src-tauri
// First: npm install && npm run build in ../example
import assert from "node:assert/strict"
import {createServer} from "node:http"
import {readFile} from "node:fs/promises"
import {webkit} from "playwright"

const dist = new URL("../example/dist/", import.meta.url)
const types = {html: "text/html", js: "text/javascript", css: "text/css"}
const server = createServer(async (request, response) => {
  const path = request.url === "/" ? "index.html" : request.url.slice(1)
  try { response.setHeader("content-type", types[path.split(".").pop()] || "text/plain"); response.end(await readFile(new URL(path, dist))) }
  catch { response.statusCode = 404; response.end() }
}).listen(0, "127.0.0.1")
await new Promise(ready => server.once("listening", ready))

const browser = await webkit.launch(), page = await browser.newPage({viewport: {width: 520, height: 310}}), errors = []
page.on("pageerror", error => errors.push(error.message))
await page.addInitScript(() => {
  window.calls = []
  window.__TAURI_INTERNALS__ = {invoke: async (cmd, args) => { window.calls.push([cmd, args]); return cmd.endsWith("|speak") ? true : null }}
})
try {
  await page.goto(`http://127.0.0.1:${server.address().port}/`)
  await page.fill("#text", "Tea.")
  await page.click("#now")
  await page.waitForFunction(() => document.querySelector("output").value === "Done")
  await page.click("#stop")
  await page.click("#remind")
  await page.waitForFunction(() => /ten seconds/.test(document.querySelector("output").value) && window.calls.length === 3)
  assert.deepEqual(await page.evaluate(() => window.calls.map(call => call[0])), ["plugin:kanti-tts|speak", "plugin:kanti-tts|stop", "remind"])
  assert.equal(await page.evaluate(() => window.calls[0][1].text), "Tea.")
  assert.deepEqual(await page.evaluate(() => window.calls[2][1]), {text: "Tea.", seconds: 10})
  assert(await page.evaluate(() => document.documentElement.scrollHeight <= innerHeight && document.documentElement.scrollWidth <= innerWidth), "the page fits the window")
  assert.deepEqual(errors, [])
  if (process.env.SHOT) await page.screenshot({path: process.env.SHOT})
  console.log("tauri page: PASS")
} finally { await browser.close(); server.close() }
