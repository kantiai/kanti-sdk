#if __FAST_MATH__
#error Disable fast math for Kanti
#endif
#pragma clang fp contract(off)
#define KT_WEIGHTS "kt_weights.h"
#include <string.h>
#include "kt.h"
#include "g2p.h"

#ifdef _WIN32
#define API __declspec(dllexport)
#else
#define API __attribute__((visibility("default")))
#endif

/* kt_say splits into 256-token windows after a 1024-id conversion.
   Probe with spare space so a full buffer cannot silently drop the tail. */
static size_t boundary(const char *s, size_t end) {
    size_t space = 0;
    for (size_t i = end; i > end/2; --i) {
        if ((unsigned char)s[i] <= ' ') {
            if (s[i-1] == '.' || s[i-1] == '?' || s[i-1] == '!') return i;
            if (!space) space = i;
        }
    }
    if (space) return space;
    while (end && ((unsigned char)s[end] & 0xc0) == 0x80) --end;
    return end;
}

API void voice_init(void) { kt_init(); }

API int voice_render(const char *s, uint32_t seed, kt_sink sink, void *user) {
    char piece[4096 + 16];
    uint8_t ids[1040];
    int spoken = 0;
    for (size_t left = strlen(s); left;) {
        size_t n = left > 4096 ? boundary(s, 4096) : left;
        int count;
        for (;;) {
            if (!n) return -1;
            memcpy(piece, s, n);
            memset(piece + n, 0, 16);
            count = esp_g2p_text_to_ids(piece, ids, sizeof ids, NULL);
            if (count < 1024) break;
            n = boundary(s, n / 2);
        }
        if (count >= 3) {
            if (kt_say(piece, seed, sink, user) <= 0) return -1;
            spoken = 1;
        }
        s += n;
        left -= n;
    }
    return spoken ? 0 : -1;
}

#ifdef __wasm__
__attribute__((import_module("env"), import_name("pcm")))
extern void pcm(const int16_t *, int, void *);
int render(const char *s, uint32_t seed) { return voice_render(s, seed, pcm, NULL); }
#endif
