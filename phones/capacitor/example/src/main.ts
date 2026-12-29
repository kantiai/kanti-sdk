import { KantiTts } from "@kantiai/capacitor-kanti-tts";

export async function runDemo(): Promise<void> {
  const wav = await KantiTts.sayWav("Your coffee is ready.");
  console.log("Generated WAV bytes:", wav.byteLength, "at", KantiTts.sampleRate, "Hz");
  await KantiTts.speak("Your coffee is ready.");
}
