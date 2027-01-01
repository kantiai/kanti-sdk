/* Reads a text of any length. kt_say() refuses more than 1,023 phonemes, so a longer
   text is cut after a sentence, or else at a space, and the parts follow each other.
   A text that fits goes to kt_say() as it is. Returns the samples written, < 0 on error. */
#ifndef KT_LONG_H
#define KT_LONG_H

#include <string.h>
#include "kt.h"
#include "g2p.h"

static size_t kt_cut(const char *s, size_t end) {
    size_t space = 0;
    for (size_t i = end; i > end / 2; --i) {
        if ((unsigned char)s[i] <= ' ') {
            if (s[i - 1] == '.' || s[i - 1] == '?' || s[i - 1] == '!') return i;
            if (!space) space = i;
        }
    }
    if (space) return space;
    while (end && ((unsigned char)s[end] & 0xc0) == 0x80) --end;
    return end;
}

static int kt_say_long(const char *s, uint32_t seed, kt_sink out, void *user) {
    char piece[4096 + 16];
    uint8_t ids[1040];
    int total = 0;
    for (size_t left = strlen(s); left;) {
        size_t n = left > 4096 ? kt_cut(s, 4096) : left;
        int count, got;
        for (;;) {
            if (!n) return -1;
            memcpy(piece, s, n);
            memset(piece + n, 0, 16);
            count = esp_g2p_text_to_ids(piece, ids, (int)sizeof ids, NULL);
            if (count < 1024) break;
            n = kt_cut(s, n / 2);
        }
        if (count >= 3) {
            got = kt_say(piece, seed, out, user);
            if (got <= 0) return -1;
            total += got;
        }
        s += n;
        left -= n;
    }
    return total ? total : -1;
}

#endif
