#!/usr/bin/env node
/**
 * Kanti Tiny hook for Claude Code, OpenAI Codex CLI, Cursor, Windsurf, and similar coding agents.
 * Speaks offline when a task finishes or needs your answer/permission, with zero API keys.
 */
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { spawn, spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import { KantiWasmEngine, KantiEmptyTextError, DEFAULT_SEED, SAMPLE_RATE } from "./kanti-wasm.mjs";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(__dirname, "..");

export { SAMPLE_RATE, DEFAULT_SEED, KantiEmptyTextError };

export function summarizeAssistantText(text, maxChars = 160) {
  const cleaned = String(text || "")
    .replace(/```[\s\S]*?```/g, " ")
    .replace(/`([^`]+)`/g, "$1")
    .replace(/[#*_>\[\]()]/g, " ")
    .replace(/\s+/g, " ")
    .trim();
  if (!cleaned) return "";
  const firstSentence = cleaned.match(/^[^.!?]+[.!?]/);
  const candidate = firstSentence ? firstSentence[0].trim() : cleaned;
  if (candidate.length <= maxChars) return candidate;
  return candidate.slice(0, maxChars).replace(/\s+\S*$/, "") + ".";
}

export function formatAgentEvent(payload, toolName = "Assistant") {
  if (!payload || typeof payload !== "object") {
    return `${toolName} finished.`;
  }

  // Claude Code hook events: Notification, Stop, SubagentStop
  const event = payload.hook_event_name || payload.event || payload.type || "";
  if (event === "Notification") {
    const ntype = payload.notification_type || "";
    const msg = summarizeAssistantText(payload.message || payload.title || "");
    if (ntype === "permission_prompt") {
      return msg ? `Claude needs permission. ${msg}` : "Claude needs your permission.";
    }
    if (ntype === "idle_prompt" || ntype === "elicitation_dialog") {
      return msg ? `Claude is waiting for your answer. ${msg}` : "Claude is waiting for your answer.";
    }
    return msg || "Claude sent a notification.";
  }

  // Claude Code and Codex share these event names. Without --tool it is Claude Code.
  const who = toolName === "Assistant" ? "Claude" : toolName;
  if (event === "Stop") {
    const summary = summarizeAssistantText(payload.last_assistant_message || "");
    if (summary.endsWith("?")) return `${who} has a question. ${summary}`;
    return summary ? `${who} finished. ${summary}` : `${who} finished the task.`;
  }

  if (event === "SubagentStop") {
    return `${who} subagent finished.`;
  }

  if (event === "PermissionRequest") {
    const reason = summarizeAssistantText(payload.tool_input?.description || "");
    return reason ? `${who} needs permission. ${reason}` : `${who} needs your permission.`;
  }

  // OpenAI Codex CLI notify payload: { "type": "agent-turn-complete", "last-assistant-message": "..." }
  if (event === "agent-turn-complete") {
    const msg = summarizeAssistantText(payload["last-assistant-message"] || payload.message || "");
    if (msg && msg.endsWith("?")) {
      return `Codex has a question. ${msg}`;
    }
    return msg ? `Codex finished. ${msg}` : "Codex finished the turn.";
  }

  // Generic JSON payload: { status, message, needs_input }
  if (payload.needs_input) {
    const msg = summarizeAssistantText(payload.message || "");
    return msg ? `${toolName} needs your answer. ${msg}` : `${toolName} needs your answer.`;
  }
  const generic = summarizeAssistantText(payload.message || payload.summary || "");
  return generic ? `${toolName} finished. ${generic}` : `${toolName} finished.`;
}

let cachedEngine = null;
export async function getEngine(wasmPath) {
  if (cachedEngine) return cachedEngine;
  const localWasm = path.join(__dirname, "wasm/kanti.wasm");
  const resolved = wasmPath || (fs.existsSync(localWasm) ? localWasm : path.join(repoRoot, "core/wasm/build/kanti.wasm"));
  cachedEngine = await KantiWasmEngine.fromBytes(fs.readFileSync(resolved));
  return cachedEngine;
}

export async function say(text, opts = {}) {
  const engine = await getEngine(opts.wasmPath);
  return engine.say(text, opts);
}

export async function sayWav(text, opts = {}) {
  const engine = await getEngine(opts.wasmPath);
  return engine.sayWav(text, opts);
}

function playWavSync(wavBytes) {
  const lockPath = path.join(os.tmpdir(), "kanti-agent-hook.lock");
  let gotLock = false;
  for (let i = 0; i < 60; i++) {
    try {
      fs.mkdirSync(lockPath);
      gotLock = true;
      break;
    } catch (_) {
      Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 100);
    }
  }
  const wavPath = path.join(os.tmpdir(), `kanti-agent-${process.pid}-${Date.now()}.wav`);
  try {
    fs.writeFileSync(wavPath, wavBytes);
    if (process.platform === "darwin") {
      spawnSync("afplay", [wavPath], { stdio: "ignore" });
    } else if (process.platform === "win32") {
      const esc = wavPath.replace(/'/g, "''");
      spawnSync("powershell", ["-NoProfile", "-Command", `(New-Object System.Media.SoundPlayer '${esc}').PlaySync()`], { stdio: "ignore" });
    } else {
      for (const [cmd, args] of [
        ["paplay", [wavPath]],
        ["aplay", ["-q", wavPath]],
        ["pw-play", [wavPath]],
        ["ffplay", ["-nodisp", "-autoexit", "-loglevel", "quiet", wavPath]],
      ]) {
        const res = spawnSync(cmd, args, { stdio: "ignore" });
        if (!res.error && res.status === 0) break;
      }
    }
  } finally {
    try { fs.unlinkSync(wavPath); } catch (_) {}
    if (gotLock) {
      try { fs.rmdirSync(lockPath); } catch (_) {}
    }
  }
}

async function main() {
  const args = process.argv.slice(2);
  let toolName = "Assistant";
  let dryRun = false;
  let outWav = null;
  let jsonArg = null;
  let text = null;
  let background = false;

  for (let i = 0; i < args.length; i++) {
    if (args[i] === "--tool" && args[i + 1]) toolName = args[++i];
    else if (args[i] === "--dry-run") dryRun = true;
    else if (args[i] === "--background") background = true;
    else if (args[i] === "--say" && args[i + 1]) text = args[++i];
    else if ((args[i] === "-o" || args[i] === "--wav") && args[i + 1]) outWav = args[++i];
    else if (!jsonArg) jsonArg = args[i];
  }

  let raw = jsonArg || "";
  if (!raw && text === null && !process.stdin.isTTY) {
    raw = fs.readFileSync(0, "utf8").trim();
  }
  let payload = {};
  if (raw) {
    try {
      payload = JSON.parse(raw);
    } catch (_) {
      payload = { message: raw };
    }
  }

  const spoken = text ?? formatAgentEvent(payload, toolName);
  if (dryRun) {
    process.stdout.write(spoken + "\n");
    return;
  }
  if (background) {
    // The assistant goes on at once, and the sentence is spoken even if the assistant closes.
    spawn(process.execPath, [fileURLToPath(import.meta.url), "--say", spoken], { detached: true, stdio: "ignore" }).unref();
    return;
  }
  const wav = await sayWav(spoken);
  if (outWav) {
    fs.writeFileSync(outWav, wav);
  } else {
    playWavSync(wav);
  }
}

function isMainEntry() {
  if (!process.argv[1]) return false;
  try {
    return fs.realpathSync(process.argv[1]) === fs.realpathSync(fileURLToPath(import.meta.url));
  } catch (_) {
    return path.resolve(process.argv[1]) === path.resolve(fileURLToPath(import.meta.url));
  }
}

if (isMainEntry()) {
  main().catch((err) => {
    console.error(err.message || err);
    process.exit(1);
  });
}
