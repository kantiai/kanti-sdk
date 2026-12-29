/*
 * C99 FFI entry points for Flutter dart:ffi plugin.
 * Compiles alongside unchanged engine/kt.c and engine/g2p.c.
 *
 * Copyright 2026 Kanti AI. Licensed under Apache-2.0.
 */
#include "kanti_flutter_ffi.h"
#include "kt.h"

#include <ctype.h>
#include <stdlib.h>
#include <string.h>

#if defined(_WIN32)
#include <windows.h>
static INIT_ONCE g_lock_once = INIT_ONCE_STATIC_INIT;
static CRITICAL_SECTION g_mutex;
static BOOL CALLBACK init_cs(PINIT_ONCE once, PVOID param, PVOID *ctx) {
    (void)once; (void)param; (void)ctx;
    InitializeCriticalSection(&g_mutex);
    return TRUE;
}
static void lock_engine(void) {
    InitOnceExecuteOnce(&g_lock_once, init_cs, NULL, NULL);
    EnterCriticalSection(&g_mutex);
}
static void unlock_engine(void) {
    LeaveCriticalSection(&g_mutex);
}
#else
#include <pthread.h>
static pthread_mutex_t g_mutex = PTHREAD_MUTEX_INITIALIZER;
static void lock_engine(void) { pthread_mutex_lock(&g_mutex); }
static void unlock_engine(void) { pthread_mutex_unlock(&g_mutex); }
#endif

#define KANTI_SAMPLE_RATE 24000
#define KANTI_DEFAULT_SEED 0x5EED1234u

#define KANTI_OK 0
#define KANTI_ERR_NULL -1
#define KANTI_ERR_EMPTY -2
#define KANTI_ERR_SYNTH -3
#define KANTI_ERR_OOM -4

static int g_inited = 0;

static void ensure_init_locked(void) {
    if (!g_inited) {
        kt_init();
        g_inited = 1;
    }
}

static int is_blank(const char *s) {
    const unsigned char *p = (const unsigned char *)s;
    while (*p) {
        if (!isspace(*p)) return 0;
        p++;
    }
    return 1;
}

KANTI_FLUTTER_API int32_t kanti_sample_rate(void) { return KANTI_SAMPLE_RATE; }
KANTI_FLUTTER_API uint32_t kanti_default_seed(void) { return KANTI_DEFAULT_SEED; }

KANTI_FLUTTER_API int32_t kanti_init(void) {
    lock_engine();
    ensure_init_locked();
    unlock_engine();
    return KANTI_OK;
}

typedef struct {
    int16_t *data;
    int32_t len;
    int32_t cap;
    int oom;
} pcm_vec_t;

static void vec_sink(const int16_t *pcm, int n, void *user) {
    pcm_vec_t *v = (pcm_vec_t *)user;
    if (v->oom || n <= 0) return;
    if (v->len + n > v->cap) {
        int32_t next_cap = v->cap ? v->cap * 2 : 16384;
        while (next_cap < v->len + n) {
            if (next_cap > 1073741823) { v->oom = 1; return; }
            next_cap *= 2;
        }
        int16_t *next = (int16_t *)realloc(v->data, (size_t)next_cap * sizeof(int16_t));
        if (!next) { v->oom = 1; return; }
        v->data = next;
        v->cap = next_cap;
    }
    memcpy(v->data + v->len, pcm, (size_t)n * sizeof(int16_t));
    v->len += n;
}

KANTI_FLUTTER_API int32_t kanti_say_pcm(
    const char *text,
    uint32_t seed,
    int16_t **out_pcm,
    int32_t *out_samples
) {
    if (!text || !out_pcm || !out_samples) return KANTI_ERR_NULL;
    *out_pcm = NULL;
    *out_samples = 0;
    if (is_blank(text)) return KANTI_ERR_EMPTY;

    uint32_t use_seed = seed ? seed : KANTI_DEFAULT_SEED;
    pcm_vec_t vec;
    memset(&vec, 0, sizeof(vec));

    lock_engine();
    ensure_init_locked();
    int total = kt_say(text, use_seed, vec_sink, &vec);
    unlock_engine();

    if (vec.oom) {
        free(vec.data);
        return KANTI_ERR_OOM;
    }
    if (total <= 0 || vec.len <= 0) {
        free(vec.data);
        return KANTI_ERR_SYNTH;
    }
    *out_pcm = vec.data;
    *out_samples = vec.len;
    return KANTI_OK;
}

static void le16(uint8_t *p, uint16_t v) {
    p[0] = (uint8_t)(v & 0xFFu);
    p[1] = (uint8_t)((v >> 8) & 0xFFu);
}

static void le32(uint8_t *p, uint32_t v) {
    p[0] = (uint8_t)(v & 0xFFu);
    p[1] = (uint8_t)((v >> 8) & 0xFFu);
    p[2] = (uint8_t)((v >> 16) & 0xFFu);
    p[3] = (uint8_t)((v >> 24) & 0xFFu);
}

KANTI_FLUTTER_API int32_t kanti_say_wav(
    const char *text,
    uint32_t seed,
    uint8_t **out_wav,
    int32_t *out_bytes
) {
    if (!text || !out_wav || !out_bytes) return KANTI_ERR_NULL;
    *out_wav = NULL;
    *out_bytes = 0;

    int16_t *pcm = NULL;
    int32_t samples = 0;
    int32_t rc = kanti_say_pcm(text, seed, &pcm, &samples);
    if (rc != KANTI_OK) return rc;

    uint32_t data_bytes = (uint32_t)samples * 2u;
    uint32_t total_bytes = 44u + data_bytes;
    uint8_t *wav = (uint8_t *)malloc(total_bytes);
    if (!wav) {
        free(pcm);
        return KANTI_ERR_OOM;
    }
    memcpy(wav + 0, "RIFF", 4);
    le32(wav + 4, 36u + data_bytes);
    memcpy(wav + 8, "WAVEfmt ", 8);
    le32(wav + 16, 16u);
    le16(wav + 20, 1u);
    le16(wav + 22, 1u);
    le32(wav + 24, KANTI_SAMPLE_RATE);
    le32(wav + 28, KANTI_SAMPLE_RATE * 2u);
    le16(wav + 32, 2u);
    le16(wav + 34, 16u);
    memcpy(wav + 36, "data", 4);
    le32(wav + 40, data_bytes);
    uint8_t *dst = wav + 44;
    for (int32_t i = 0; i < samples; i++) {
        uint16_t v = (uint16_t)pcm[i];
        dst[2 * i] = (uint8_t)(v & 0xFFu);
        dst[2 * i + 1] = (uint8_t)((v >> 8) & 0xFFu);
    }
    free(pcm);
    *out_wav = wav;
    *out_bytes = (int32_t)total_bytes;
    return KANTI_OK;
}

static void flutter_stream_sink(const int16_t *pcm, int n, void *user) {
    kanti_flutter_chunk_cb cb = (kanti_flutter_chunk_cb)user;
    if (cb && n > 0) {
        cb(pcm, (int32_t)n);
    }
}

KANTI_FLUTTER_API int32_t kanti_stream(
    const char *text,
    uint32_t seed,
    kanti_flutter_chunk_cb cb
) {
    if (!text) return KANTI_ERR_NULL;
    if (is_blank(text)) return KANTI_ERR_EMPTY;
    uint32_t use_seed = seed ? seed : KANTI_DEFAULT_SEED;
    lock_engine();
    ensure_init_locked();
    int total = kt_say(text, use_seed, flutter_stream_sink, (void *)cb);
    unlock_engine();
    if (total <= 0) return KANTI_ERR_SYNTH;
    return (int32_t)total;
}

KANTI_FLUTTER_API void *kanti_alloc(size_t bytes) {
    return malloc(bytes ? bytes : 1);
}

KANTI_FLUTTER_API void kanti_free(void *ptr) {
    free(ptr);
}
