"use strict";

function formatDurationSpoken(seconds) {
  const s = Math.max(1, Math.round(seconds));
  if (s < 60) return `${s} ${s === 1 ? "second" : "seconds"}`;
  const m = Math.floor(s / 60);
  const rem = s % 60;
  if (rem === 0) return `${m} ${m === 1 ? "minute" : "minutes"}`;
  return `${m} ${m === 1 ? "minute" : "minutes"} ${rem} ${rem === 1 ? "second" : "seconds"}`;
}

function formatTaskAnnouncement(taskName, exitCode, durationSeconds) {
  const cleanName = (taskName || "Task").replace(/[_:/-]+/g, " ").replace(/\s+/g, " ").trim();
  const dur = formatDurationSpoken(durationSeconds);
  if (exitCode === 0) {
    return `${cleanName} finished in ${dur}.`;
  }
  if (typeof exitCode === "number") {
    return `${cleanName} failed with exit code ${exitCode} after ${dur}.`;
  }
  return `${cleanName} ended after ${dur}.`;
}

function formatDiagnosticSpoken(diagnostic) {
  const sevMap = {
    0: "Error",
    1: "Warning",
    2: "Info",
    3: "Hint",
  };
  const sev = sevMap[diagnostic.severity] || "Diagnostic";
  const line = (diagnostic.range && diagnostic.range.start ? diagnostic.range.start.line : 0) + 1;
  const msg = String(diagnostic.message || "").replace(/\s+/g, " ").trim();
  if (!msg) return `${sev} on line ${line}.`;
  return `Line ${line}, ${sev.toLowerCase()}: ${msg}`;
}

function sanitizeForSpeech(text, maxChars = 12000) {
  const trimmed = String(text || "").replace(/\r\n/g, "\n").trim();
  if (trimmed.length <= maxChars) return trimmed;
  return trimmed.slice(0, maxChars);
}

module.exports = {
  formatDurationSpoken,
  formatTaskAnnouncement,
  formatDiagnosticSpoken,
  sanitizeForSpeech,
};
