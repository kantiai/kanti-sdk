#include "kanti.hpp"

#include <cstdint>
#include <fstream>
#include <iostream>
#include <sstream>
#include <string>
#include <vector>

static uint32_t fnv1a_pcm(const int16_t* pcm, size_t n, uint32_t sum = 2166136261u) {
    for (size_t i = 0; i < n; ++i) {
        uint16_t v = static_cast<uint16_t>(pcm[i]);
        sum = (sum ^ (v & 255u)) * 16777619u;
        sum = (sum ^ (v >> 8)) * 16777619u;
    }
    return sum;
}

static uint32_t fnv1a_bytes(const uint8_t* buf, size_t n) {
    uint32_t sum = 2166136261u;
    for (size_t i = 0; i < n; ++i) {
        sum = (sum ^ buf[i]) * 16777619u;
    }
    return sum;
}

int main(int argc, char** argv) {
    const std::string sent_path = argc > 1 ? argv[1] : "../test/sentences.txt";
    const std::string exp_path = argc > 2 ? argv[2] : "../test/expected.txt";

    if (kanti::sample_rate() != 24000 || kanti::abi_version() != KANTI_ABI_VERSION) {
        std::cerr << "FAIL: metadata mismatch\n";
        return 1;
    }

    // Empty text throws typed kanti::Error with EmptyText
    try {
        (void)kanti::say("   ");
        std::cerr << "FAIL: expected EmptyText error\n";
        return 1;
    } catch (const kanti::Error& e) {
        if (e.code() != kanti::ErrorCode::EmptyText) {
            std::cerr << "FAIL: wrong error code\n";
            return 1;
        }
    }

    // Early abort via bool callback
    int chunks = 0;
    try {
        (void)kanti::stream("Hello, welcome to Kanti.", [&](const int16_t*, size_t) -> bool {
            chunks++;
            return false;
        });
        std::cerr << "FAIL: expected Aborted error\n";
        return 1;
    } catch (const kanti::Error& e) {
        if (e.code() != kanti::ErrorCode::Aborted || chunks != 1) {
            std::cerr << "FAIL: unexpected abort result\n";
            return 1;
        }
    }

    std::ifstream fs(sent_path);
    std::ifstream fe(exp_path);
    if (!fs || !fe) {
        std::cerr << "FAIL: could not open test files\n";
        return 1;
    }

    std::string line;
    std::string s1, s2;
    int n1 = 0, n2 = 0;
    uint32_t h1 = 0, h2 = 0;
    int count = 0;

    while (std::getline(fs, line)) {
        if (!line.empty() && line.back() == '\r') line.pop_back();
        int idx = 0, exp_n = 0;
        uint32_t exp_h = 0;
        if (!(fe >> idx >> exp_n >> exp_h)) {
            std::cerr << "FAIL: short expected.txt\n";
            return 1;
        }
        count++;
        if (count == 1) { s1 = line; n1 = exp_n; h1 = exp_h; }
        if (count == 2) { s2 = line; n2 = exp_n; h2 = exp_h; }

        // 1) say()
        auto pcm = kanti::say(line);
        if (static_cast<int>(pcm.size()) != exp_n || fnv1a_pcm(pcm.data(), pcm.size()) != exp_h) {
            std::cerr << "FAIL say line " << idx << "\n";
            return 1;
        }

        // 2) stream()
        uint32_t ssum = 2166136261u;
        int got_n = kanti::stream(line, [&](const int16_t* p, size_t n) {
            ssum = fnv1a_pcm(p, n, ssum);
        });
        if (got_n != exp_n || ssum != exp_h) {
            std::cerr << "FAIL stream line " << idx << "\n";
            return 1;
        }

        // 3) wav()
        auto w = kanti::wav(line);
        if (w.size() != 44u + static_cast<size_t>(exp_n) * 2u ||
            fnv1a_bytes(w.data() + 44, w.size() - 44) != exp_h) {
            std::cerr << "FAIL wav line " << idx << "\n";
            return 1;
        }
    }

    if (count != 50) {
        std::cerr << "FAIL: expected 50 sentences, got " << count << "\n";
        return 1;
    }

    // Async non-blocking synthesis
    auto f1 = kanti::say_async(s1);
    auto f2 = kanti::say_async(s2);
    auto p1 = f1.get();
    auto p2 = f2.get();
    if (static_cast<int>(p1.size()) != n1 || fnv1a_pcm(p1.data(), p1.size()) != h1 ||
        static_cast<int>(p2.size()) != n2 || fnv1a_pcm(p2.data(), p2.size()) != h2) {
        std::cerr << "FAIL: async synthesis mismatch\n";
        return 1;
    }

    std::cout << "kanti-cpp: " << count << " of " << count << " sentences match sample for sample\n";
    return 0;
}
