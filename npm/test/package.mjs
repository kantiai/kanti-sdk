import {readFileSync, mkdtempSync, rmSync} from "node:fs"
import {tmpdir} from "node:os"
import {join} from "node:path"
import {gzipSync} from "node:zlib"
import {execFileSync} from "node:child_process"
import assert from "node:assert/strict"
import {check} from "./check.mjs"
const dir = mkdtempSync(join(tmpdir(), "kanti-"))
try {
  const archive = "kanti-tts-1.0.4.tgz"
  execFileSync("tar", ["-xzf", archive, "-C", dir])
  const pkg = join(dir, "package")
  const wav = join(dir, "out.wav")
  execFileSync(process.execPath, [join(pkg, "cli.js"), readFileSync("../test/sentences.txt","utf8").split("\n")[0], wav])
  const buf = readFileSync(wav)
  assert.equal(buf.toString("ascii", 0, 4), "RIFF")
  assert.equal(buf.toString("ascii", 8, 16), "WAVEfmt ")
  assert.equal(buf.readUInt32LE(24), 24000)
  assert.equal(buf.readUInt32LE(40), buf.length - 44)
  check(new Int16Array(buf.buffer, buf.byteOffset + 44, (buf.length-44)/2), readFileSync("../test/expected.txt","utf8").split("\n")[0])
  for (const name of ["LICENSE","CMUDICT-LICENSE","NOTICE"])
    assert.deepEqual(readFileSync(join(pkg, name)), readFileSync("../" + name))
  const size = ["index.js","voice.js","core.js"].reduce((n, p) => n + gzipSync(readFileSync(join(pkg,p)), {level:9}).length, 0)
  console.log("Packed CLI, notices and WAV passed. Browser gzip bytes", size, "tarball", readFileSync(archive).length)
} finally { rmSync(dir, {recursive: true}) }
