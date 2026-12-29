#pragma once
#include "esphome/core/component.h"
#include "freertos/FreeRTOS.h"
#include "freertos/queue.h"
#include <kanti.h>
#include <string>

namespace esphome::kanti_tts {
class Kanti : public Component {
 public:
  void setup() override;
  kanti_status speak(const std::string &text, uint32_t seed = KANTI_SEED);
 protected:
  struct Job { char *text; uint32_t seed; };
  QueueHandle_t queue_{nullptr};
  static void work(void *ctx);
};
}
