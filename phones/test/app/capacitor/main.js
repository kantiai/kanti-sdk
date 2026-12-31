import { KantiTts } from "@kantiai/capacitor-kanti-tts";
import { sentences, expected } from "./proof.js";

function sum(pcm) {
  let h = 2166136261;
  for (let i = 0; i < pcm.length; i++) {
    const v = pcm[i] & 0xffff;
    h = Math.imul(h ^ (v & 255), 16777619) >>> 0;
    h = Math.imul(h ^ (v >> 8), 16777619) >>> 0;
  }
  return String(h);
}

async function run() {
  let ok = 0;
  for (let i = 0; i < sentences.length; i++) {
    const pcm = await KantiTts.say(sentences[i]);
    if (`${i + 1} ${pcm.length} ${sum(pcm)}` === expected[i]) ok++;
    else console.log(`KANTI line ${i + 1} differs: ${pcm.length} ${sum(pcm)}`);
  }
  const wav = await KantiTts.sayWav("Hello.");
  let chunks = 0;
  await KantiTts.stream("Hello.", () => { chunks++; });
  await KantiTts.speak("Your coffee is ready.");
  return `KANTI-PROOF ${ok} of ${sentences.length}, wav ${wav.length}, chunks ${chunks}, spoke`;
}

run().catch((e) => `KANTI-PROOF FAILED ${e}`).then((line) => {
  document.body.textContent = line;
  console.log(line);
});
