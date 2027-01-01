// Serve the tarball like a CDN under a versioned path on a different origin.
import {execFileSync} from "node:child_process"
import {mkdtempSync, readFileSync, rmSync} from "node:fs"
import {createServer} from "node:http"
import {tmpdir} from "node:os"
import {join} from "node:path"
import {exercise} from "../../test/web.mjs"
import assert from "node:assert/strict"

const dir = mkdtempSync(join(tmpdir(),"kanti-cdn-"))
const requests = new Set()
const cdn = createServer((req,res) => {
  const match = /^\/npm\/kanti-tts@1\.0\.2\/(index|element|voice|core)\.js$/.exec(req.url)
  if (!match) return res.writeHead(404).end()
  requests.add(match[1])
  res.writeHead(200, {"Content-Type":"text/javascript","Access-Control-Allow-Origin":"*"})
  res.end(readFileSync(join(dir,"package",match[1]+".js")))
})
try {
  execFileSync("tar", ["-xzf","npm/kanti-tts-1.0.4.tgz","-C",dir])
  await new Promise(ok => cdn.listen(0,"127.0.0.1",ok))
  const url = "http://127.0.0.1:" + cdn.address().port + "/npm/kanti-tts@1.0.4/"
  await exercise((req,res) => {
    res.writeHead(200,{"Content-Type":"text/html"})
    res.end(`<!doctype html>
      <input aria-label="Text"><kanti-say></kanti-say>
      <script type="module" src="${url}element.js"></script>
      <script type="module">
        import {speak} from "${url}index.js"
        const line = document.querySelector("input")
        line.oninput = () => document.querySelector("kanti-say").setAttribute("text", line.value)
        speak("Hello").catch(e => window.blocked = e.code)
      </script>`)
  },{setup:async page => {
    assert.equal(await page.evaluate(() => window.blocked),"GESTURE")
    assert.deepEqual([...requests].sort(), ["core","element","index","voice"])
    console.log("Packed cross-origin module and script tag loaded")
  }})
} finally {
  cdn.closeAllConnections()
  cdn.close()
  rmSync(dir,{recursive:true})
}
