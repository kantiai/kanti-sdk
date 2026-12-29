#include <KantiTTS.h>
#include <ESP_I2S.h>
#include <LittleFS.h>

class Speaker {
public:
  File file;
  bool write(const int16_t *p, size_t n) {
    return file.write(reinterpret_cast<const uint8_t *>(p), n*2) == n*2;
  }
  bool play(unsigned rate) {
    file.close();
    file = LittleFS.open("/hello.pcm", "r");
    if (!file) return false;
    I2SClass bus;
    bus.setPins(4, 5, 6);
    if (!bus.begin(I2S_MODE_STD, rate*2, I2S_DATA_BIT_WIDTH_16BIT, I2S_SLOT_MODE_STEREO)) return false;
    int16_t prev = 0;
    while (file.available()) {
      int16_t mono[128], stereo[512];
      size_t bytes = file.read(reinterpret_cast<uint8_t *>(mono), sizeof mono);
      if (!bytes || bytes > sizeof mono || bytes % 2) return false;
      for (size_t i=0; i<bytes/2; ++i) {
        stereo[4*i] = stereo[4*i+1] = (prev + mono[i])/2;
        stereo[4*i+2] = stereo[4*i+3] = prev = mono[i];
      }
      if (bus.write(reinterpret_cast<uint8_t *>(stereo), bytes*4) != bytes*4) return false;
    }
    delay(200);
    bus.end();
    return true;
  }
};

void setup() {
  Serial.begin(115200);
  if (!LittleFS.begin(false)) {
    Serial.println("Mount failed. Prepare a LittleFS partition.");
    return;
  }
  Speaker player;
  player.file = LittleFS.open("/hello.pcm", "w");
  if (!player.file || KantiTTS::speak("Hello, I am Kanti.", player).status != KANTI_OK)
    Serial.println("Check the file space and I2S wiring.");
  player.file.close();
}
void loop() { delay(1000); }
