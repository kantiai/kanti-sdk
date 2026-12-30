/* SPDX-License-Identifier: Apache-2.0 */
#define _POSIX_C_SOURCE 200809L
#include <inttypes.h>
#include <stdio.h>
#include <time.h>
#include "kt.h"

#define SDK "b3b1a1b4af8a7033f7c579476844b91dcd60866c"
#define SEED 0x5EED1234u

typedef struct { uint32_t samples, hash; } Row;
static const char *const text[] = {
    "Does anyone have a feel for how much of it is still relevant?",
    "I think it's basically a lesson in what not to do.",
    "I do the visual design, my partner does the technical design."
};
static const Row expected[] = {
    {74112, 1297264276}, {69504, 306031322}, {91776, 737569563}
};

static void sink(const int16_t *pcm, int count, void *user) {
    Row *r = user;
    r->samples += count;
    for (int i = 0; i < count; i++) {
        uint16_t v = (uint16_t)pcm[i];
        r->hash = (r->hash ^ (v & 255u)) * 16777619u;
        r->hash = (r->hash ^ (v >> 8)) * 16777619u;
    }
}

static int render(const char *line, Row *r) {
    *r = (Row){0, 2166136261u};
    int n = kt_say(line, SEED, sink, r);
    return n > 0 && (uint32_t)n == r->samples;
}

/* A board supplies a monotonic clock in nanoseconds. Negative means failure. */
static int64_t measure(int64_t (*now)(void), Row rows[3]) {
    Row warm;
    kt_init();
    if (!render("Hello, I am Kanti.", &warm)) return -1;
    int64_t start = now();
    if (start < 0) return -1;
    for (int i = 0; i < 3; i++)
        if (!render(text[i], &rows[i])) return -1;
    int64_t end = now();
    if (end <= start) return -1;
    for (int i = 0; i < 3; i++)
        if (rows[i].samples != expected[i].samples || rows[i].hash != expected[i].hash)
            return -1;
    return end - start;
}

static int64_t now_ns(void) {
    struct timespec t;
    if (clock_gettime(CLOCK_MONOTONIC, &t)) return -1;
    return (int64_t)t.tv_sec * 1000000000 + t.tv_nsec;
}

int main(void) {
    Row rows[3];
    int64_t elapsed = measure(now_ns, rows);
    if (elapsed < 0) {
        fputs("Check the clock, voice and reference rows. No result.\n", stderr);
        return 1;
    }
    printf("sprint-v1 native | Kanti Tiny 24 kHz | SDK %s\n", SDK);
    for (int i = 0; i < 3; i++)
        printf("%d %" PRIu32 " %" PRIu32 "\n", i + 1, rows[i].samples, rows[i].hash);
    printf("Made 9.808 seconds of speech in %.9f seconds\n", elapsed / 1e9);
    return 0;
}
