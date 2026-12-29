(function () {
  "use strict";

  function extractPostText(root, selector) {
    const container = root.closest(selector) || document.querySelector(selector) || document.body;
    const clone = container.cloneNode(true);
    clone.querySelectorAll(".kanti-listen-player, script, style, nav, footer, pre, code").forEach((n) => n.remove());
    return (clone.textContent || "").replace(/\s+/g, " ").trim();
  }

  function initPlayer(root) {
    const playBtn = root.querySelector("[data-kanti-play]");
    const stopBtn = root.querySelector("[data-kanti-stop]");
    const statusEl = root.querySelector("[data-kanti-status]");
    const wasmUrl = root.getAttribute("data-kanti-wasm");
    const workerUrl = root.getAttribute("data-kanti-worker");
    const selector = root.getAttribute("data-kanti-selector") || "article, .entry-content, main";

    let worker = null;
    let audioCtx = null;
    let source = null;

    function stop() {
      if (source) { try { source.stop(); } catch (_) {} source = null; }
      stopBtn.hidden = true;
      statusEl.textContent = "Ready";
    }

    playBtn.addEventListener("click", () => {
      const text = extractPostText(root, selector);
      if (!text) { statusEl.textContent = "No readable post text found."; return; }
      stop();
      statusEl.textContent = "Generating voice in browser...";
      if (!worker) worker = new Worker(workerUrl);
      worker.onmessage = async (ev) => {
        if (!ev.data.ok) { statusEl.textContent = ev.data.error; return; }
        const pcm = new Int16Array(ev.data.pcm);
        if (!audioCtx) audioCtx = new (window.AudioContext || window.webkitAudioContext)();
        if (audioCtx.state === "suspended") await audioCtx.resume();
        const buf = audioCtx.createBuffer(1, pcm.length, 24000);
        const ch = buf.getChannelData(0);
        for (let i = 0; i < pcm.length; i++) ch[i] = pcm[i] / 32768;
        source = audioCtx.createBufferSource();
        source.buffer = buf;
        source.connect(audioCtx.destination);
        stopBtn.hidden = false;
        statusEl.textContent = "Playing (" + (pcm.length / 24000).toFixed(1) + " s)";
        source.onended = () => { source = null; stopBtn.hidden = true; statusEl.textContent = "Finished"; };
        source.start();
      };
      worker.postMessage({ id: 1, wasmUrl, text, seed: 0x5EED1234 });
    });

    stopBtn.addEventListener("click", stop);
  }

  function initAll() {
    document.querySelectorAll(".kanti-listen-player").forEach((el) => {
      if (el.dataset.kantiBound) return;
      el.dataset.kantiBound = "1";
      initPlayer(el);
    });
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", initAll);
  } else {
    initAll();
  }
})();
