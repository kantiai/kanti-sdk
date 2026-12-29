#!/usr/bin/env node
import { formatAgentEvent, sayWav } from "../kanti-agent-hook.mjs";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const msg = formatAgentEvent(
  { hook_event_name: "Stop", last_assistant_message: "All 14 unit tests are green. Ready for review." },
  "Claude"
);
const wav = await sayWav(msg);
const out = path.join(__dirname, "agent-done.wav");
fs.writeFileSync(out, wav);
console.log(`Spoke: "${msg}" -> ${out} (${wav.length} bytes)`);
