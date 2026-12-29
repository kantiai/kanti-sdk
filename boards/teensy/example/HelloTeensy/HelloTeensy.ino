#include <KantiTTS.h>
#include <SD.h>

int writeCard(const int16_t *p, size_t n, void *ctx) {
  return static_cast<File *>(ctx)->write((const uint8_t *)p, 2*n) == 2*n ? 0 : 1;
}
void setup() {
  Serial.begin(115200);
  if (!SD.begin(BUILTIN_SDCARD)) { Serial.println("Insert a FAT card."); return; }
  File file = SD.open("KANTI.RAW", FILE_WRITE_BEGIN);
  if (!file || !file.truncate(0)) { Serial.println("Cannot open KANTI.RAW"); return; }
  auto r = KantiTTS::stream("Hello, I am Kanti.", writeCard, &file);
  file.close();
  Serial.printf("Status %d, %u samples\n", (int)r.status, (unsigned)r.count);
}
void loop() {}
