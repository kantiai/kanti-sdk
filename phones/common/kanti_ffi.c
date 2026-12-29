/*
 * Shared C99 FFI bridge implementation for Kanti Tiny.
 * Compiles with -std=c99 -O3 -ffp-contract=off alongside unchanged engine/kt.c and engine/g2p.c.
 *
 * Copyright 2026 Kanti AI. Licensed under Apache-2.0.
 */
#include "kanti_ffi.h"
#include "kt.h"

#include <ctype.h>
#include <stdlib.h>
#include <string.h>

#if defined(__wasm__) || defined(__EMSCRIPTEN__) || defined(KANTI_NO_THREADS)
static void lock_engine(void) {}
static void unlock_engine(void) {}
#elif defined(_WIN32)
#include <windows.h>
static INIT_ONCE g_lock_once = INIT_ONCE_STATIC_INIT;
static CRITICAL_SECTION g_engine_cs;
static BOOL CALLBACK init_cs_cb(PINIT_ONCE once, PVOID param, PVOID *ctx) {
    (void)once; (void)param; (void)ctx;
    InitializeCriticalSection(&g_engine_cs);
    return TRUE;
}
static void lock_engine(void) {
    InitOnceExecuteOnce(&g_lock_once, init_cs_cb, NULL, NULL);
    EnterCriticalSection(&g_engine_cs);
}
static void unlock_engine(void) {
    LeaveCriticalSection(&g_engine_cs);
}
#else
#include <pthread.h>
static pthread_mutex_t g_engine_mutex = PTHREAD_MUTEX_INITIALIZER;
static void lock_engine(void) {
    pthread_mutex_lock(&g_engine_mutex);
}
static void unlock_engine(void) {
    pthread_mutex_unlock(&g_engine_mutex);
}
#endif

static int g_initialized = 0;

static void ensure_init_locked(void) {
    if (!g_initialized) {
        kt_init();
        g_initialized = 1;
    }
}

static int is_blank_text(const char *text) {
    const unsigned char *p = (const unsigned char *)text;
    while (*p) {
        if (!isspace(*p)) return 0;
        p++;
    }
    return 1;
}

KANTI_API int kanti_sample_rate(void) {
    return KANTI_SAMPLE_RATE;
}

KANTI_API uint32_t kanti_default_seed(void) {
    return KANTI_DEFAULT_SEED;
}

KANTI_API const char *kanti_error_message(int code) {
    switch (code) {
        case KANTI_OK: return "ok";
        case KANTI_ERR_NULL_INPUT: return "text must not be null";
        case KANTI_ERR_EMPTY_TEXT: return "text must not be empty or whitespace";
        case KANTI_ERR_SYNTHESIS_FAILED: return "engine produced no speech for the input text";
        case KANTI_ERR_OUT_OF_MEMORY: return "out of memory";
        default: return "unknown error";
    }
}

KANTI_API int kanti_init(void) {
    lock_engine();
    ensure_init_locked();
    unlock_engine();
    return KANTI_OK;
}

typedef struct {
    int16_t *data;
    int len;
    int cap;
    int oom;
} pcm_vec_t;

static void pcm_vec_sink(const int16_t *pcm, int n, void *user) {
    pcm_vec_t *v = (pcm_vec_t *)user;
    if (v->oom || n <= 0) return;
    if (v->len + n > v->cap) {
        int next_cap = v->cap ? v->cap * 2 : 16384;
        while (next_cap < v->len + n) {
            if (next_cap > 1073741823) { v->oom = 1; return; }
            next_cap *= 2;
        }
        int16_t *next = (int16_t *)realloc(v->data, (size_t)next_cap * sizeof(int16_t));
        if (!next) {
            v->oom = 1;
            return;
        }
        v->data = next;
        v->cap = next_cap;
    }
    memcpy(v->data + v->len, pcm, (size_t)n * sizeof(int16_t));
    v->len += n;
}

KANTI_API int kanti_say_pcm(const char *text, uint32_t seed, int16_t **out_pcm, int *out_samples) {
    if (!text || !out_pcm || !out_samples) return KANTI_ERR_NULL_INPUT;
    *out_pcm = NULL;
    *out_samples = 0;
    if (is_blank_text(text)) return KANTI_ERR_EMPTY_TEXT;

    uint32_t use_seed = seed ? seed : KANTI_DEFAULT_SEED;
    pcm_vec_t vec;
    memset(&vec, 0, sizeof(vec));

    lock_engine();
    ensure_init_locked();
    int total = kt_say(text, use_seed, pcm_vec_sink, &vec);
    unlock_engine();

    if (vec.oom) {
        free(vec.data);
        return KANTI_ERR_OUT_OF_MEMORY;
    }
    if (total <= 0 || vec.len <= 0) {
        free(vec.data);
        return KANTI_ERR_SYNTHESIS_FAILED;
    }

    *out_pcm = vec.data;
    *out_samples = vec.len;
    return KANTI_OK;
}

static void write_le16(uint8_t *p, uint16_t v) {
    p[0] = (uint8_t)(v & 0xFFu);
    p[1] = (uint8_t)((v >> 8) & 0xFFu);
}

static void write_le32(uint8_t *p, uint32_t v) {
    p[0] = (uint8_t)(v & 0xFFu);
    p[1] = (uint8_t)((v >> 8) & 0xFFu);
    p[2] = (uint8_t)((v >> 16) & 0xFFu);
    p[3] = (uint8_t)((v >> 24) & 0xFFu);
}

KANTI_API int kanti_say_wav(const char *text, uint32_t seed, uint8_t **out_wav, int *out_bytes) {
    if (!text || !out_wav || !out_bytes) return KANTI_ERR_NULL_INPUT;
    *out_wav = NULL;
    *out_bytes = 0;

    int16_t *pcm = NULL;
    int samples = 0;
    int rc = kanti_say_pcm(text, seed, &pcm, &samples);
    if (rc != KANTI_OK) return rc;

    uint32_t data_bytes = (uint32_t)samples * 2u;
    uint32_t total_bytes = 44u + data_bytes;
    uint8_t *wav = (uint8_t *)malloc(total_bytes);
    if (!wav) {
        free(pcm);
        return KANTI_ERR_OUT_OF_MEMORY;
    }

    memcpy(wav + 0, "RIFF", 4);
    write_le32(wav + 4, 36u + data_bytes);
    memcpy(wav + 8, "WAVEfmt ", 8);
    write_le32(wav + 16, 16u);
    write_le16(wav + 20, 1u);
    write_le16(wav + 22, 1u);
    write_le32(wav + 24, (uint32_t)KANTI_SAMPLE_RATE);
    write_le32(wav + 28, (uint32_t)(KANTI_SAMPLE_RATE * 2));
    write_le16(wav + 32, 2u);
    write_le16(wav + 34, 16u);
    memcpy(wav + 36, "data", 4);
    write_le32(wav + 40, data_bytes);

    uint8_t *dst = wav + 44;
    for (int i = 0; i < samples; i++) {
        uint16_t v = (uint16_t)pcm[i];
        dst[2 * i] = (uint8_t)(v & 0xFFu);
        dst[2 * i + 1] = (uint8_t)((v >> 8) & 0xFFu);
    }

    free(pcm);
    *out_wav = wav;
    *out_bytes = (int)total_bytes;
    return KANTI_OK;
}

typedef struct {
    kanti_samples_cb cb;
    void *user;
} stream_ctx_t;

static void stream_sink(const int16_t *pcm, int n, void *user) {
    stream_ctx_t *ctx = (stream_ctx_t *)user;
    if (ctx->cb && n > 0) {
        ctx->cb(pcm, n, ctx->user);
    }
}

KANTI_API int kanti_stream(const char *text, uint32_t seed, kanti_samples_cb cb, void *user) {
    if (!text) return KANTI_ERR_NULL_INPUT;
    if (is_blank_text(text)) return KANTI_ERR_EMPTY_TEXT;

    uint32_t use_seed = seed ? seed : KANTI_DEFAULT_SEED;
    stream_ctx_t ctx;
    ctx.cb = cb;
    ctx.user = user;

    lock_engine();
    ensure_init_locked();
    int total = kt_say(text, use_seed, stream_sink, &ctx);
    unlock_engine();

    if (total <= 0) return KANTI_ERR_SYNTHESIS_FAILED;
    return total;
}

KANTI_API void kanti_free(void *ptr) {
    free(ptr);
}
