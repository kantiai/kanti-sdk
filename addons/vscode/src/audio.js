"use strict";

const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const { spawn } = require("node:child_process");

class AudioPlayer {
  constructor() {
    this._proc = null;
    this._tmpFile = null;
    this._stopped = false;
  }

  stop() {
    this._stopped = true;
    if (this._proc) {
      try {
        this._proc.kill("SIGTERM");
      } catch (_) {}
      this._proc = null;
    }
    this._cleanup();
  }

  _cleanup() {
    if (this._tmpFile) {
      try {
        fs.unlinkSync(this._tmpFile);
      } catch (_) {}
      this._tmpFile = null;
    }
  }

  playWavBuffer(wavBuffer) {
    this.stop();
    this._stopped = false;
    const tmp = path.join(
      os.tmpdir(),
      `kanti-vscode-${process.pid}-${Date.now()}.wav`
    );
    fs.writeFileSync(tmp, wavBuffer);
    this._tmpFile = tmp;

    return new Promise((resolve, reject) => {
      const candidates = this._playerCandidates(tmp);
      const tryNext = (idx) => {
        if (this._stopped) {
          this._cleanup();
          resolve();
          return;
        }
        if (idx >= candidates.length) {
          this._cleanup();
          reject(new Error("No supported system audio player found (afplay, paplay, aplay, ffplay, or powershell)."));
          return;
        }
        const [cmd, args] = candidates[idx];
        const child = spawn(cmd, args, { stdio: "ignore" });
        this._proc = child;
        let settled = false;
        child.on("error", () => {
          if (settled) return;
          settled = true;
          if (this._proc === child) this._proc = null;
          tryNext(idx + 1);
        });
        child.on("exit", (code) => {
          if (settled) return;
          settled = true;
          if (this._proc === child) this._proc = null;
          if (!this._stopped && code && code !== 0 && idx + 1 < candidates.length) {
            tryNext(idx + 1);
            return;
          }
          this._cleanup();
          resolve();
        });
      };
      tryNext(0);
    });
  }

  _playerCandidates(filePath) {
    if (process.env.KANTI_AUDIO_PLAYER) {
      return [[process.env.KANTI_AUDIO_PLAYER, [filePath]]];
    }
    if (process.platform === "darwin") {
      return [["afplay", [filePath]]];
    }
    if (process.platform === "win32") {
      const escaped = filePath.replace(/'/g, "''");
      return [
        [
          "powershell",
          [
            "-NoProfile",
            "-NonInteractive",
            "-Command",
            `(New-Object System.Media.SoundPlayer '${escaped}').PlaySync()`,
          ],
        ],
      ];
    }
    return [
      ["paplay", [filePath]],
      ["aplay", ["-q", filePath]],
      ["pw-play", [filePath]],
      ["ffplay", ["-nodisp", "-autoexit", "-loglevel", "quiet", filePath]],
    ];
  }
}

module.exports = { AudioPlayer };
