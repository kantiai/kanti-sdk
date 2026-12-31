// Kanti Tiny on a simulated ESP32-S3: type a sentence, watch the chip make the speech.
// The simulator has no loudspeaker, so the loudness is drawn. On a real board, add a MAX98357A
// amplifier and open File > Examples > KantiTTS > HelloSpeaker: the same call, and you hear it.
// https://kantiai.com/?utm_source=wokwi&utm_medium=listing
#include <KantiTTS.h>

const size_t WINDOW = KantiTTS::sampleRate / 20;  // one line for each 50 ms
size_t samples, filled;
int32_t peak;

void row() {
  int bars = min(peak / 400, (int32_t)60);
  Serial.printf("%5.2f s |", (float)samples / KantiTTS::sampleRate);
  while (bars-- > 0) Serial.print('#');
  Serial.println();
  peak = filled = 0;
}

// Kanti hands over at most 192 samples (8 ms) at a time, as it makes them.
int draw(const int16_t *pcm, size_t count, void *) {
  for (size_t i = 0; i < count; i++) {
    peak = max(peak, (int32_t)abs(pcm[i]));
    samples++;
    if (++filled == WINDOW) row();
  }
  return 0;
}

void speak(const String &text) {
  Serial.printf("\n\"%s\"\n", text.c_str());
  samples = filled = peak = 0;
  uint32_t start = millis();
  kanti_result r = KantiTTS::stream(text.c_str(), draw);
  if (r.status != KANTI_OK) {
    Serial.printf("Kanti answered %d. Type an English sentence.\n", (int)r.status);
    return;
  }
  if (filled) row();
  Serial.printf("%u samples, %.2f s of speech, made in %.2f s on this chip. No cloud.\nType a sentence:\n",
                (unsigned)samples, (float)samples / KantiTTS::sampleRate, (millis() - start) / 1000.0f);
}

void setup() {
  Serial.begin(115200);
  delay(500);
  speak("Hello, I am Kanti. I live on this chip.");
}

void loop() {
  if (Serial.available()) {
    String text = Serial.readStringUntil('\n');
    text.trim();
    if (text.length()) speak(text);
  }
  delay(10);
}
