#include <KantiTTS.h>
#include <SPI.h>
#include <SD.h>

bool header(File &f, uint32_t count) {
  uint32_t h[] = {0x46464952, 36u + count*2, 0x45564157, 0x20746d66, 16,
                  0x00010001, 24000, 48000, 0x00100002, 0x61746164, count*2};
  return f.seek(0) && f.write(reinterpret_cast<const uint8_t *>(h), sizeof h) == sizeof h;
}
int savePCM(const int16_t *p, size_t n, void *user) {
  File &f = *static_cast<File *>(user);
  return f.write(reinterpret_cast<const uint8_t *>(p), n*2) == n*2 ? 0 : 1;
}
void setup() {
  Serial.begin(115200);
  SPI.begin(4, 5, 6, 7);
  if (!SD.begin(7)) { Serial.println("Check SD wiring."); return; }
  File f = SD.open("/hello.wav", "w");
  if (!f || !header(f, 0)) { Serial.println("Cannot create hello.wav"); return; }
  auto result = KantiTTS::stream("Hello, I am Kanti.", savePCM, &f);
  bool ok = result.status == KANTI_OK && header(f, result.count);
  f.close();
  Serial.println(ok ? "Saved hello.wav" : "Write failed.");
}
void loop() { delay(1000); }
