/*
 * Shared C99 FFI bridge for Kanti Tiny (24 kHz mono 16-bit PCM).
 *
 * Wraps the static-state engine (engine/kt.c, engine/g2p.c) behind a mutex,
 * validates input text, and provides PCM, WAV, and streaming callbacks.
 *
 * Copyright 2026 Kanti AI. Licensed under Apache-2.0.
 */
#ifndef KANTI_FFI_H
#define KANTI_FFI_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#if defined(_WIN32)
  #if defined(KANTI_FFI_BUILD_DLL)
    #define KANTI_API __declspec(dllexport)
  #else
    #define KANTI_API
  #endif
#elif defined(__GNUC__) || defined(__clang__)
  #define KANTI_API __attribute__((visibility("default")))
#else
  #define KANTI_API
#endif

#define KANTI_SAMPLE_RATE 24000
#define KANTI_DEFAULT_SEED 0x5EED1234u
#define KANTI_HOP_SAMPLES 192

typedef enum {
    KANTI_OK = 0,
    KANTI_ERR_NULL_INPUT = -1,
    KANTI_ERR_EMPTY_TEXT = -2,
    KANTI_ERR_SYNTHESIS_FAILED = -3,
    KANTI_ERR_OUT_OF_MEMORY = -4
} kanti_error_t;

typedef void (*kanti_samples_cb)(const int16_t *pcm, int count, void *user);

KANTI_API int kanti_sample_rate(void);
KANTI_API uint32_t kanti_default_seed(void);
KANTI_API const char *kanti_error_message(int code);

/* Thread-safe one-time unpack of Kanti Tiny tables. Safe to call repeatedly. */
KANTI_API int kanti_init(void);

/*
 * Synthesize full 16-bit mono PCM at 24 kHz.
 * Caller frees *out_pcm with kanti_free().
 * Pass seed = 0 to use KANTI_DEFAULT_SEED (0x5EED1234).
 */
KANTI_API int kanti_say_pcm(const char *text, uint32_t seed, int16_t **out_pcm, int *out_samples);

/*
 * Synthesize a complete 24 kHz 16-bit mono WAV file in memory.
 * Caller frees *out_wav with kanti_free().
 * Pass seed = 0 to use KANTI_DEFAULT_SEED (0x5EED1234).
 */
KANTI_API int kanti_say_wav(const char *text, uint32_t seed, uint8_t **out_wav, int *out_bytes);

/*
 * Stream 16-bit mono PCM in chunks (up to 192 samples = 8 ms per callback).
 * Returns total samples emitted (>= 0), or a negative kanti_error_t code.
 */
KANTI_API int kanti_stream(const char *text, uint32_t seed, kanti_samples_cb cb, void *user);

/* Free buffers returned by kanti_say_pcm or kanti_say_wav. */
KANTI_API void kanti_free(void *ptr);

#ifdef __cplusplus
}
#endif

#endif /* KANTI_FFI_H */
