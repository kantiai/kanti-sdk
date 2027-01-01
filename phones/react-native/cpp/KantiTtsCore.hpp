#ifndef KANTI_RN_CORE_HPP
#define KANTI_RN_CORE_HPP

#include <cstdint>
#include <functional>
#include <string>
#include <vector>

namespace kanti {

constexpr int kSampleRate = 24000;
constexpr uint32_t kDefaultSeed = 0x5EED1234u;

void warmUp();
std::vector<int16_t> sayPcm(const std::string &text, uint32_t seed = kDefaultSeed, float speed = 1.0f);
int streamPcm(
    const std::string &text,
    uint32_t seed,
    const std::function<void(const int16_t *, int)> &onChunk,
    float speed = 1.0f
);

} // namespace kanti

#endif // KANTI_RN_CORE_HPP
