#pragma once

#include <cstdint>
#include <functional>
#include <memory>
#include <mutex>
#include <stdexcept>
#include <string>
#include <thread>
#include <vector>

class ofxKantiEmptyTextError : public std::invalid_argument {
public:
    explicit ofxKantiEmptyTextError(const std::string &msg = "Text to speak must not be empty.")
        : std::invalid_argument(msg) {}
};

class ofxKanti {
public:
    static constexpr int SAMPLE_RATE = 24000;
    static constexpr uint32_t DEFAULT_SEED = 0x5EED1234u;

    ofxKanti();
    ~ofxKanti();

    void setup();

    std::vector<int16_t> say(const std::string &text, uint32_t seed = DEFAULT_SEED);
    std::vector<uint8_t> sayWav(const std::string &text, uint32_t seed = DEFAULT_SEED);
    int stream(const std::string &text, std::function<bool(const int16_t *, int)> onSamples, uint32_t seed = DEFAULT_SEED);

    /* Non-blocking: synthesizes on a worker thread and queues resampled floats for audioOut(). */
    void speakAsync(const std::string &text, uint32_t seed = DEFAULT_SEED);
    void stop();

    /* Fill an interleaved audio output buffer inside ofBaseApp::audioOut(). */
    void mixInto(float *output, size_t numFrames, int numChannels, double outputSampleRate);

private:
    struct PlaybackState {
        std::mutex mutex;
        std::vector<int16_t> activePcm;
        double playPos = 0.0;
        bool playing = false;
        uint64_t epoch = 0;
        bool destroyed = false;
    };
    std::shared_ptr<PlaybackState> state;
};
