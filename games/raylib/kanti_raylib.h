/* Kanti Tiny for raylib, plain C. Text goes in, a normal raylib Wave comes out.
   Compile kanti.c with your game: cc game.c kanti/kanti.c -lraylib -lm */
#ifndef KANTI_RAYLIB_H
#define KANTI_RAYLIB_H
#include "raylib.h"
#include <math.h>
#include <stdint.h>
#include <string.h>
#if defined(__cplusplus)
extern "C" {
#endif
int voice_render(const char *text, uint32_t seed, void (*sink)(const int16_t *, int, void *), void *user);

typedef struct { int16_t *data; unsigned count, room; bool full; } KantiBuffer;

static void KantiCollect(const int16_t *samples, int n, void *user)
{
    KantiBuffer *b = (KantiBuffer *)user;
    if (b->full) return;
    if (b->count + n > b->room) {
        unsigned room = b->room ? b->room*2 : 48000;
        while (room < b->count + n) room *= 2;
        int16_t *more = (int16_t *)MemRealloc(b->data, room*2);
        if (!more) { b->full = true; return; }
        b->data = more;
        b->room = room;
    }
    memcpy(b->data + b->count, samples, n*2);
    b->count += n;
}

/* Speech as a Wave: 24000 Hz, 16 bit, mono. Free it with UnloadWave.
   Blank text gives an empty Wave (IsWaveValid is false). Call it from one thread at a time. */
static inline Wave LoadWaveKanti(const char *text, uint32_t seed)
{
    KantiBuffer b = { 0 };
    Wave wave = { 0 };
    if (!text || voice_render(text, seed ? seed : 0x5EED1234u, KantiCollect, &b) || b.full) {
        MemFree(b.data);
        TraceLog(LOG_WARNING, "KANTI: No speech in this text");
        return wave;
    }
    wave.frameCount = b.count;
    wave.sampleRate = 24000;
    wave.sampleSize = 16;
    wave.channels = 1;
    wave.data = b.data;
    return wave;
}

/* How loud the line is after this many seconds, from 0 to 1. Use it for a mouth. */
static inline float GetWaveLoudness(Wave wave, float seconds)
{
    if (!wave.data || seconds < 0) return 0;
    unsigned from = (unsigned)(seconds*wave.sampleRate), to = from + wave.sampleRate/50;
    if (to > wave.frameCount) to = wave.frameCount;
    if (from >= to) return 0;
    float sum = 0;
    for (unsigned i = from; i < to; i++) {
        float x = ((const int16_t *)wave.data)[i]/32768.0f;
        sum += x*x;
    }
    float level = 6*sqrtf(sum/(to - from));
    return level > 1 ? 1 : level;
}
#if defined(__cplusplus)
}
#endif
#endif
