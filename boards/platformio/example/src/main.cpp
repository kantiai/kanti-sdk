#include <Arduino.h>
#include <KantiTTS.h>

int serialPCM(const int16_t *pcm, size_t count, void *) {
  size_t bytes = count * sizeof(*pcm);
  return Serial.write(reinterpret_cast<const uint8_t *>(pcm), bytes) == bytes ? 0 : 1;
}

void setup() {
  Serial.begin(921600);
}

// Send a byte to request one raw PCM recording.
void loop() {
  if (Serial.available()) {
    Serial.read();
    KantiTTS::stream("Hello, I am Kanti.", serialPCM);
    Serial.flush();
  }
  delay(10);
}
