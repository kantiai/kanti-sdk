#include "KantiTtsCore.hpp"

#include <cstring>
#include <mutex>
#include <stdexcept>

extern "C" {
#include "kt.h"
#include "kt_long.h"
}

namespace kanti {
namespace {

std::mutex g_engine_mutex;
bool g_inited = false;

void ensureInitLocked() {
    if (!g_inited) {
        kt_init();
        g_inited = true;
    }
}

void vecSink(const int16_t *pcm, int n, void *user) {
    if (!pcm || n <= 0) return;
    auto *out = static_cast<std::vector<int16_t> *>(user);
    out->insert(out->end(), pcm, pcm + n);
}

struct StreamBridge {
    const std::function<void(const int16_t *, int)> *cb;
};

void streamSink(const int16_t *pcm, int n, void *user) {
    if (!pcm || n <= 0) return;
    auto *b = static_cast<StreamBridge *>(user);
    if (b && b->cb && *(b->cb)) {
        (*(b->cb))(pcm, n);
    }
}

} // namespace

void warmUp() {
    std::lock_guard<std::mutex> lock(g_engine_mutex);
    ensureInitLocked();
}

std::vector<int16_t> sayPcm(const std::string &text, uint32_t seed, float speed) {
    uint32_t useSeed = seed ? seed : kDefaultSeed;
    std::vector<int16_t> out;
    out.reserve(16384);
    int total = 0;
    {
        std::lock_guard<std::mutex> lock(g_engine_mutex);
        ensureInitLocked();
        kt_speed(speed);
        total = kt_say_long(text.c_str(), useSeed, vecSink, &out);
    }
    if (total <= 0 || out.empty()) {
        throw std::runtime_error("Kanti Tiny produced no speech for the input text.");
    }
    return out;
}

int streamPcm(
    const std::string &text,
    uint32_t seed,
    const std::function<void(const int16_t *, int)> &onChunk,
    float speed
) {
    uint32_t useSeed = seed ? seed : kDefaultSeed;
    StreamBridge bridge{&onChunk};
    int total = 0;
    {
        std::lock_guard<std::mutex> lock(g_engine_mutex);
        ensureInitLocked();
        kt_speed(speed);
        total = kt_say_long(text.c_str(), useSeed, streamSink, &bridge);
    }
    if (total <= 0) {
        throw std::runtime_error("Kanti Tiny produced no speech for the input text.");
    }
    return total;
}

} // namespace kanti
