#include "ofxKanti.h"
#include "kanti_lib.h"

#include <algorithm>
#include <cstring>

ofxKanti::ofxKanti() : state(std::make_shared<PlaybackState>()) {}
ofxKanti::~ofxKanti() {
    std::lock_guard<std::mutex> lock(state->mutex);
    state->destroyed = true;
    state->epoch++;
    state->playing = false;
    state->playPos = 0.0;
    state->activePcm.clear();
}

void ofxKanti::setup() {
    kanti_init();
}

static bool isBlank(const std::string &s) {
    for (unsigned char c : s) {
        if (c > ' ') return false;
    }
    return true;
}

std::vector<int16_t> ofxKanti::say(const std::string &text, uint32_t seed) {
    if (isBlank(text)) throw ofxKantiEmptyTextError();
    int16_t *pcm = nullptr;
    int n = kanti_say_pcm(text.c_str(), seed, &pcm);
    if (n == KANTI_ERR_EMPTY) throw ofxKantiEmptyTextError();
    if (n <= 0 || !pcm) throw std::runtime_error("Kanti Tiny synthesis failed");
    std::vector<int16_t> out(pcm, pcm + n);
    kanti_free(pcm);
    return out;
}

std::vector<uint8_t> ofxKanti::sayWav(const std::string &text, uint32_t seed) {
    if (isBlank(text)) throw ofxKantiEmptyTextError();
    uint8_t *wav = nullptr;
    int n = kanti_say_wav(text.c_str(), seed, &wav);
    if (n == KANTI_ERR_EMPTY) throw ofxKantiEmptyTextError();
    if (n <= 0 || !wav) throw std::runtime_error("Kanti Tiny WAV synthesis failed");
    std::vector<uint8_t> out(wav, wav + n);
    kanti_free(wav);
    return out;
}

struct StreamBridge {
    std::function<bool(const int16_t *, int)> *cb;
};

static int cStreamCb(const int16_t *pcm, int n, void *user) {
    auto *b = static_cast<StreamBridge *>(user);
    return (*(b->cb))(pcm, n) ? 0 : 1;
}

int ofxKanti::stream(const std::string &text, std::function<bool(const int16_t *, int)> onSamples, uint32_t seed) {
    if (isBlank(text)) throw ofxKantiEmptyTextError();
    StreamBridge bridge{&onSamples};
    int rc = kanti_stream(text.c_str(), seed, cStreamCb, &bridge);
    if (rc == KANTI_ERR_EMPTY) throw ofxKantiEmptyTextError();
    if (rc < 0) throw std::runtime_error("Kanti Tiny stream synthesis failed");
    return rc;
}

void ofxKanti::speakAsync(const std::string &text, uint32_t seed) {
    if (isBlank(text)) throw ofxKantiEmptyTextError();
    auto st = state;
    uint64_t myEpoch;
    {
        std::lock_guard<std::mutex> lock(st->mutex);
        myEpoch = ++st->epoch;
    }
    std::thread([st, text, seed, myEpoch]() {
        int16_t *pcm = nullptr;
        int n = kanti_say_pcm(text.c_str(), seed, &pcm);
        if (n <= 0 || !pcm) return;
        std::vector<int16_t> buf(pcm, pcm + n);
        kanti_free(pcm);
        std::lock_guard<std::mutex> lock(st->mutex);
        if (st->destroyed || st->epoch != myEpoch) return;
        st->activePcm = std::move(buf);
        st->playPos = 0.0;
        st->playing = true;
    }).detach();
}

void ofxKanti::stop() {
    std::lock_guard<std::mutex> lock(state->mutex);
    state->epoch++;
    state->playing = false;
    state->playPos = 0.0;
    state->activePcm.clear();
}

void ofxKanti::mixInto(float *output, size_t numFrames, int numChannels, double outputSampleRate) {
    std::unique_lock<std::mutex> lock(state->mutex, std::try_to_lock);
    if (!lock.owns_lock() || !state->playing || state->activePcm.empty()) return;
    double step = static_cast<double>(SAMPLE_RATE) / (outputSampleRate > 0.0 ? outputSampleRate : 44100.0);
    for (size_t i = 0; i < numFrames; i++) {
        if (state->playPos >= static_cast<double>(state->activePcm.size())) {
            state->playing = false;
            break;
        }
        size_t idx = static_cast<size_t>(state->playPos);
        double frac = state->playPos - static_cast<double>(idx);
        float s0 = static_cast<float>(state->activePcm[idx]) / 32768.0f;
        float s1 = (idx + 1 < state->activePcm.size()) ? static_cast<float>(state->activePcm[idx + 1]) / 32768.0f : 0.0f;
        float sample = s0 + (s1 - s0) * static_cast<float>(frac);
        for (int c = 0; c < numChannels; c++) {
            output[i * static_cast<size_t>(numChannels) + static_cast<size_t>(c)] += sample;
        }
        state->playPos += step;
    }
}
