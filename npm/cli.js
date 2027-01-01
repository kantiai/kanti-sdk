#!/usr/bin/env node
import {writeFile, rename, unlink} from "node:fs/promises"
import {randomUUID} from "node:crypto"
import {say, wav} from "kanti-tts"

try {
  const usage = 'Usage: kanti-tts "Your text" out.wav [--speed 0.5 to 2]'
  const args = process.argv.slice(2)
  let speed = 1
  const at = args.length > 2 ? args.findIndex(arg => /^--speed(=|$)/.test(arg)) : -1
  if (at >= 0) {
    const [name, value] = args.splice(at, args[at] === "--speed" ? 2 : 1)
    speed = Number(name.split("=")[1] || value || NaN)
  }
  if (args.length !== 2 || Number.isNaN(speed)) throw new Error(usage)
  const [text, target] = args
  const data = wav(await say(text, {speed}))
  const part = target + "." + randomUUID() + ".part"
  try {
    await writeFile(part, data, {flag: "wx"})
    await rename(part, target)
  } catch (err) {
    if (err.code !== "EEXIST") await unlink(part).catch(() => {})
    throw err
  }
} catch (err) {
  console.error(err.message)
  process.exitCode = 1
}
