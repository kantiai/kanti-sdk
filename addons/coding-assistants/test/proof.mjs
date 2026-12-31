import fs from "node:fs";
import path from "node:path";
import assert from "node:assert/strict";
import { fileURLToPath } from "node:url";
import { formatAgentEvent, say, sayWav, KantiEmptyTextError } from "../kanti-agent-hook.mjs";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(__dirname, "../..");

// Test Claude Code and Codex hook payload formatting
assert.equal(
  formatAgentEvent({ hook_event_name: "Notification", notification_type: "permission_prompt", message: "Allow running git status?" }),
  "Claude needs permission. Allow running git status?"
);
assert.equal(
  formatAgentEvent({ hook_event_name: "Stop", last_assistant_message: "Refactored the parser. All tests pass." }),
  "Claude finished. Refactored the parser."
);
assert.equal(
  formatAgentEvent({ type: "agent-turn-complete", "last-assistant-message": "Should I drop the legacy table?" }, "Codex"),
  "Codex has a question. Should I drop the legacy table?"
);
assert.equal(
  formatAgentEvent({ type: "agent-turn-complete", "last-assistant-message": "Migration completed cleanly." }, "Codex"),
  "Codex finished. Migration completed cleanly."
);

assert.equal(
  formatAgentEvent({ hook_event_name: "Stop", last_assistant_message: "All 212 tests pass." }, "Codex"),
  "Codex finished. All 212 tests pass."
);
assert.equal(
  formatAgentEvent({ hook_event_name: "Stop", last_assistant_message: "Should I push it?" }, "Codex"),
  "Codex has a question. Should I push it?"
);
assert.equal(
  formatAgentEvent({ hook_event_name: "PermissionRequest", tool_input: { command: "npm i", description: "Install the packages?" } }, "Codex"),
  "Codex needs permission. Install the packages?"
);

// Reject empty text
await assert.rejects(() => say("  \n "), KantiEmptyTextError);

// Verify all 50 reference sentences
const sentences = fs.readFileSync(path.join(repoRoot, "test/sentences.txt"), "utf8").trim().split(/\r?\n/);
const expected = fs.readFileSync(path.join(repoRoot, "test/expected.txt"), "utf8").trim().split(/\r?\n/);

function fnv1a(pcm) {
  let sum = 2166136261 >>> 0;
  for (let i = 0; i < pcm.length; i++) {
    const v = pcm[i] & 0xffff;
    sum = Math.imul(sum ^ (v & 255), 16777619) >>> 0;
    sum = Math.imul(sum ^ (v >> 8), 16777619) >>> 0;
  }
  return sum;
}

for (let i = 0; i < sentences.length; i++) {
  const pcm = await say(sentences[i]);
  const got = `${i + 1} ${pcm.length} ${fnv1a(pcm)}`;
  assert.equal(got, expected[i], `Sentence ${i + 1} mismatch: ${got} != ${expected[i]}`);
}

const wav = await sayWav("Claude finished the task.");
assert.equal(Buffer.from(wav.subarray(0, 4)).toString("ascii"), "RIFF");
console.log("PASS coding-assistants: 50 of 50 sentences match, sample for sample");
