"use strict"; // The script of the package, outside Max: 50 sentences, sample for sample.
const fs = require("node:fs"), path = require("node:path"), assert = require("node:assert/strict"), vm = require("node:vm");
const [file, here] = [process.argv[2], __dirname];
const words = d => ["sentences", "expected"].map(n => fs.readFileSync(path.join(d, n + ".txt"), "utf8").trim().split(/\r?\n/));
const [sentences, expected] = words(fs.existsSync(path.join(here, "sentences.txt")) ? here : path.join(here, "../../test"));
const box = { module: { exports: {} }, WebAssembly, unescape, encodeURIComponent };
vm.runInNewContext(fs.readFileSync(file, "utf8"), box);
const kanti = box.module.exports;
sentences.forEach((s, i) => {
  let sum = 2166136261 >>> 0;
  const pcm = kanti.pcm(s);
  for (const v of pcm) for (const b of [v & 255, (v >> 8) & 255]) sum = Math.imul(sum ^ b, 16777619) >>> 0;
  assert.equal(`${i + 1} ${pcm.length} ${sum}`, expected[i]);
});
assert.equal(JSON.stringify(kanti.sentences("Ask Dr. Lee.  It is 7:30 PM. Go!")), '["Ask Dr. Lee.","It is 7:30 PM.","Go!"]');
console.log("PASS max: 50 of 50 sentences match, sample for sample");
