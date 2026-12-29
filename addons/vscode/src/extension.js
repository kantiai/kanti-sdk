"use strict";

const fs = require("node:fs");
const path = require("node:path");
const vscode = require("vscode");
const { KantiWorkerClient, KantiEmptyTextError, DEFAULT_SEED } = require("./engine");
const { AudioPlayer } = require("./audio");
const {
  formatTaskAnnouncement,
  formatDiagnosticSpoken,
  sanitizeForSpeech,
} = require("./format");

let client = null;
let player = null;
let statusBar = null;
const taskStarts = new Map();
let speakEpoch = 0;

function getConfig() {
  return vscode.workspace.getConfiguration("kanti");
}

function setStatus(speaking) {
  if (!statusBar) return;
  if (speaking) {
    statusBar.text = "$(unmute) Kanti: Speaking";
    statusBar.tooltip = "Click to stop Kanti Tiny speech";
    statusBar.command = "kanti.stop";
  } else {
    statusBar.text = "$(megaphone) Kanti";
    statusBar.tooltip = "Read selection with Kanti Tiny";
    statusBar.command = "kanti.readSelection";
  }
}

async function speak(text) {
  const cfg = getConfig();
  const maxChars = cfg.get("maxCharacters", 12000);
  const seed = cfg.get("seed", DEFAULT_SEED) >>> 0;
  const cleaned = sanitizeForSpeech(text, maxChars);
  if (!cleaned) {
    throw new KantiEmptyTextError();
  }
  const myEpoch = ++speakEpoch;
  player.stop();
  setStatus(true);
  try {
    const wav = await client.sayWav(cleaned, { seed });
    if (myEpoch !== speakEpoch) return;
    await player.playWavBuffer(wav);
  } finally {
    if (myEpoch === speakEpoch) {
      setStatus(false);
    }
  }
}

function stopSpeaking() {
  speakEpoch++;
  if (player) player.stop();
  setStatus(false);
}

function pickDiagnosticForEditor(editor, nextOnly, fallbackWorkspace = false) {
  if (editor) {
    const diags = vscode.languages.getDiagnostics(editor.document.uri);
    if (diags && diags.length > 0) {
      const sorted = [...diags].sort((a, b) => {
        if (a.severity !== b.severity) return a.severity - b.severity;
        return a.range.start.line - b.range.start.line;
      });
      const cursorLine = editor.selection.active.line;
      if (nextOnly) {
        const errors = diags
          .filter((d) => d.severity === vscode.DiagnosticSeverity.Error)
          .sort((a, b) => a.range.start.line - b.range.start.line);
        const list = errors.length > 0 ? errors : sorted;
        return list.find((d) => d.range.start.line > cursorLine) || list[0];
      }
      const onLine = sorted.find((d) => d.range.start.line === cursorLine);
      return onLine || sorted[0];
    }
  }
  if (!fallbackWorkspace) return null;
  const all = vscode.languages.getDiagnostics();
  for (const [, diags] of all) {
    const err = diags.find((d) => d.severity === vscode.DiagnosticSeverity.Error);
    if (err) return err;
  }
  for (const [, diags] of all) {
    if (diags.length > 0) return diags[0];
  }
  return null;
}

function activate(context) {
  const wasmPath = path.join(context.extensionPath, "wasm", "kanti.wasm");
  client = new KantiWorkerClient(wasmPath);
  player = new AudioPlayer();

  statusBar = vscode.window.createStatusBarItem(vscode.StatusBarAlignment.Right, 100);
  setStatus(false);
  statusBar.show();
  context.subscriptions.push(statusBar);

  context.subscriptions.push(
    vscode.commands.registerCommand("kanti.readSelection", async () => {
      const editor = vscode.window.activeTextEditor;
      if (!editor) {
        vscode.window.showInformationMessage("Open an editor to read text with Kanti Tiny.");
        return;
      }
      let text = editor.document.getText(editor.selection);
      if (!text.trim()) {
        text = editor.document.lineAt(editor.selection.active.line).text;
      }
      try {
        await speak(text);
      } catch (err) {
        vscode.window.showWarningMessage(`Kanti Tiny: ${err.message}`);
      }
    }),

    vscode.commands.registerCommand("kanti.readErrorLine", async () => {
      const editor = vscode.window.activeTextEditor;
      const diag = pickDiagnosticForEditor(editor, false, true);
      if (!diag) {
        await speak("No errors or warnings in this file.").catch(() => {});
        return;
      }
      try {
        await speak(formatDiagnosticSpoken(diag));
      } catch (err) {
        vscode.window.showWarningMessage(`Kanti Tiny: ${err.message}`);
      }
    }),

    vscode.commands.registerCommand("kanti.readNextError", async () => {
      const editor = vscode.window.activeTextEditor;
      const diag = pickDiagnosticForEditor(editor, true);
      if (!diag) {
        await speak("No errors in this file.").catch(() => {});
        return;
      }
      editor.selection = new vscode.Selection(diag.range.start, diag.range.start);
      editor.revealRange(diag.range, vscode.TextEditorRevealType.InCenterIfOutsideViewport);
      try {
        await speak(formatDiagnosticSpoken(diag));
      } catch (err) {
        vscode.window.showWarningMessage(`Kanti Tiny: ${err.message}`);
      }
    }),

    vscode.commands.registerCommand("kanti.speakText", async () => {
      const input = await vscode.window.showInputBox({
        prompt: "Enter English text for Kanti Tiny to speak offline",
        placeHolder: "Your build is ready.",
      });
      if (input === undefined) return;
      try {
        await speak(input);
      } catch (err) {
        vscode.window.showWarningMessage(`Kanti Tiny: ${err.message}`);
      }
    }),

    vscode.commands.registerCommand("kanti.exportSelectionWav", async () => {
      const editor = vscode.window.activeTextEditor;
      if (!editor) return;
      const text = editor.document.getText(editor.selection).trim();
      if (!text) {
        vscode.window.showWarningMessage("Select text before exporting a WAV file.");
        return;
      }
      const uri = await vscode.window.showSaveDialog({
        defaultUri: vscode.Uri.file("kanti.wav"),
        filters: { "WAV Audio": ["wav"] },
      });
      if (!uri) return;
      try {
        const cfg = getConfig();
        const seed = cfg.get("seed", DEFAULT_SEED) >>> 0;
        const wav = await client.sayWav(text, { seed });
        fs.writeFileSync(uri.fsPath, wav);
        vscode.window.showInformationMessage(`Saved Kanti Tiny speech to ${uri.fsPath}`);
      } catch (err) {
        vscode.window.showErrorMessage(`Kanti Tiny export failed: ${err.message}`);
      }
    }),

    vscode.commands.registerCommand("kanti.stop", () => {
      stopSpeaking();
    }),

    vscode.commands.registerCommand("kanti.toggleTaskAnnouncements", async () => {
      const cfg = getConfig();
      const next = !cfg.get("announceTasks", true);
      await cfg.update("announceTasks", next, vscode.ConfigurationTarget.Global);
      vscode.window.showInformationMessage(
        `Kanti Tiny task announcements ${next ? "enabled" : "disabled"}.`
      );
    }),

    vscode.tasks.onDidStartTaskProcess((e) => {
      taskStarts.set(e.execution, Date.now());
    }),

    vscode.tasks.onDidEndTaskProcess(async (e) => {
      const started = taskStarts.get(e.execution);
      taskStarts.delete(e.execution);
      const cfg = getConfig();
      if (!cfg.get("announceTasks", true)) return;
      const elapsedSec = started ? (Date.now() - started) / 1000 : 0;
      const minSec = cfg.get("taskMinSeconds", 5);
      if (elapsedSec < minSec) return;

      let message = formatTaskAnnouncement(e.execution.task.name, e.exitCode, elapsedSec);
      if (e.exitCode && e.exitCode !== 0 && cfg.get("readErrorOnFailure", true)) {
        const editor = vscode.window.activeTextEditor;
        const diag = pickDiagnosticForEditor(editor, false, true);
        if (diag && diag.severity === vscode.DiagnosticSeverity.Error) {
          message += " " + formatDiagnosticSpoken(diag);
        }
      }
      speak(message).catch(() => {});
    })
  );

  return {
    sampleRate: client.sampleRate,
    say: (text, opts) => client.say(text, opts),
    sayWav: (text, opts) => client.sayWav(text, opts),
    stream: (text, onSamples, opts) => client.stream(text, onSamples, opts),
    speak,
    stop: stopSpeaking,
  };
}

async function deactivate() {
  stopSpeaking();
  if (client) {
    await client.dispose();
    client = null;
  }
}

module.exports = { activate, deactivate };
