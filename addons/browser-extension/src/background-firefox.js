/* Firefox MV3 background script: context menu, shortcut, and direct Web Audio playback. */
"use strict";

const api = typeof browser !== "undefined" ? browser : chrome;
const MENU_ID = "kanti-read-selection";
let worker = null;
let audioCtx = null;
let activeSource = null;
let reqId = 1;
let speakEpoch = 0;
const pending = new Map();

function ensureWorker() {
  if (worker) return worker;
  worker = new Worker(api.runtime.getURL("worker.js"));
  worker.onmessage = (e) => {
    const entry = pending.get(e.data.id);
    if (!entry) return;
    pending.delete(e.data.id);
    if (e.data.ok) entry.resolve(new Int16Array(e.data.pcm));
    else entry.reject(new Error(e.data.error));
  };
  return worker;
}

function stopAudio() {
  speakEpoch++;
  if (activeSource) {
    try { activeSource.stop(); } catch (_) {}
    activeSource = null;
  }
}

async function speakText(text) {
  const cleaned = String(text || "").trim();
  if (!cleaned) return { ok: false, error: "Text to speak must not be empty." };
  stopAudio();
  const myEpoch = speakEpoch;
  const pcm = await new Promise((resolve, reject) => {
    const id = reqId++;
    pending.set(id, { resolve, reject });
    ensureWorker().postMessage({ id, text: cleaned, seed: 0x5EED1234 });
  });
  if (myEpoch !== speakEpoch) return { ok: true, canceled: true };
  if (!audioCtx) audioCtx = new AudioContext();
  if (audioCtx.state === "suspended") await audioCtx.resume();
  if (myEpoch !== speakEpoch) return { ok: true, canceled: true };
  const buf = audioCtx.createBuffer(1, pcm.length, 24000);
  const ch = buf.getChannelData(0);
  for (let i = 0; i < pcm.length; i++) ch[i] = pcm[i] / 32768;
  const src = audioCtx.createBufferSource();
  src.buffer = buf;
  src.connect(audioCtx.destination);
  activeSource = src;
  src.onended = () => { if (activeSource === src) activeSource = null; };
  src.start();
  return { ok: true, sampleCount: pcm.length, sampleRate: 24000 };
}

api.runtime.onInstalled.addListener(() => {
  api.contextMenus.removeAll(() => {
    api.contextMenus.create({
      id: MENU_ID,
      title: "Read with Kanti Tiny",
      contexts: ["selection"],
    });
  });
});

api.contextMenus.onClicked.addListener((info) => {
  if (info.menuItemId === MENU_ID && info.selectionText) {
    speakText(info.selectionText).catch(() => {});
  }
});

api.commands.onCommand.addListener(async (command) => {
  if (command === "read-selection") {
    const tabs = await api.tabs.query({ active: true, currentWindow: true });
    if (tabs[0] && tabs[0].id) {
      const results = await api.scripting.executeScript({
        target: { tabId: tabs[0].id },
        func: () => (window.getSelection ? String(window.getSelection()) : ""),
      });
      if (results && results[0] && results[0].result) speakText(results[0].result).catch(() => {});
    }
  }
});

api.runtime.onMessage.addListener((msg, _sender, sendResponse) => {
  if (!msg || msg.target !== "background") return;
  if (msg.action === "speak") {
    speakText(msg.text)
      .then((res) => sendResponse(res))
      .catch((err) => sendResponse({ ok: false, error: err && err.message ? err.message : String(err) }));
    return true;
  }
  if (msg.action === "stop") {
    stopAudio();
    sendResponse({ ok: true });
  }
});
