#include "kanti_tts.h"
#include "esphome/core/log.h"
#include "esp_heap_caps.h"
#include "driver/i2s_std.h"
#include "freertos/task.h"
#include <cstring>

namespace esphome::kanti_tts {
static const char *const TAG = "kanti_tts";

void Kanti::setup() {
  queue_ = xQueueCreate(2, sizeof(Job));
  if (!queue_ || xTaskCreate(work, "kanti", 12288, this, 2, nullptr) != pdPASS) {
    if (queue_) vQueueDelete(queue_);
    queue_ = nullptr;
    mark_failed();
  }
}

kanti_status Kanti::speak(const std::string &text, uint32_t seed) {
  if (text.find_first_not_of(" \t\r\n") == std::string::npos) return KANTI_EMPTY;
  if (!queue_) return KANTI_INVALID;
  Job job{strdup(text.c_str()), seed};
  if (!job.text) return KANTI_NO_SPACE;
  if (xQueueSend(queue_, &job, 0) == pdTRUE) return KANTI_OK;
  free(job.text);
  return KANTI_BUSY;
}

struct Audio {
  int16_t *pcm{};
  size_t used{}, capacity{};
  static int append(const int16_t *p, size_t n, void *user) {
    auto *a = static_cast<Audio *>(user);
    if (a->used + n > a->capacity) {
      size_t cap = a->capacity ? a->capacity * 2 : 32768;
      auto *ptr = static_cast<int16_t *>(heap_caps_realloc(a->pcm, 2*cap, MALLOC_CAP_SPIRAM | MALLOC_CAP_8BIT));
      if (!ptr) return 1;
      a->pcm = ptr;
      a->capacity = cap;
    }
    memcpy(a->pcm + a->used, p, n*2);
    a->used += n;
    return 0;
  }
  bool play() {
    i2s_chan_handle_t tx = nullptr;
    i2s_chan_config_t chan = I2S_CHANNEL_DEFAULT_CONFIG(I2S_NUM_AUTO, I2S_ROLE_MASTER);
    chan.auto_clear = true;
    i2s_std_config_t cfg{};
    cfg.clk_cfg = I2S_STD_CLK_DEFAULT_CONFIG(48000);
    cfg.slot_cfg = I2S_STD_PHILIPS_SLOT_DEFAULT_CONFIG(I2S_DATA_BIT_WIDTH_16BIT, I2S_SLOT_MODE_STEREO);
    cfg.gpio_cfg.mclk = I2S_GPIO_UNUSED;
    cfg.gpio_cfg.din = I2S_GPIO_UNUSED;
    cfg.gpio_cfg.bclk = GPIO_NUM_4;
    cfg.gpio_cfg.ws = GPIO_NUM_5;
    cfg.gpio_cfg.dout = GPIO_NUM_6;
    if (i2s_new_channel(&chan, &tx, nullptr) != ESP_OK) return false;
    bool enabled = i2s_channel_init_std_mode(tx, &cfg) == ESP_OK && i2s_channel_enable(tx) == ESP_OK;
    bool ok = enabled;
    for (size_t i=0; ok && i<used+4800; i+=128) {
      uint32_t chunk[256];
      for (size_t j=0; j<128; ++j) {
        uint16_t sample = i+j < used ? pcm[i+j] : 0;
        chunk[j*2] = chunk[j*2+1] = sample * 0x10001u;
      }
      size_t wrote = 0;
      ok = i2s_channel_write(tx, chunk, sizeof chunk, &wrote, 1000) == ESP_OK && wrote == sizeof chunk;
    }
    if (enabled) i2s_channel_disable(tx);
    i2s_del_channel(tx);
    return ok;
  }
  ~Audio() { free(pcm); }
};

void Kanti::work(void *ctx) {
  auto *self = static_cast<Kanti *>(ctx);
  Job job;
  while (true) {
    if (xQueueReceive(self->queue_, &job, portMAX_DELAY) != pdTRUE) continue;
    Audio audio;
    auto r = kanti_stream(job.text, job.seed, Audio::append, &audio);
    free(job.text);
    if (r.status != KANTI_OK) ESP_LOGE(TAG, "Speech failed (%d)", r.status);
    else if (!audio.play()) ESP_LOGE(TAG, "I2S failed");
  }
}
}
