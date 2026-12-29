#ifndef KANTI_FLUTTER_FFI_H
#define KANTI_FLUTTER_FFI_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#if defined(_WIN32)
  #if defined(KANTI_FFI_BUILD_DLL)
    #define KANTI_FLUTTER_API __declspec(dllexport)
  #else
    #define KANTI_FLUTTER_API
  #endif
#elif defined(__GNUC__) || defined(__clang__)
  #define KANTI_FLUTTER_API __attribute__((visibility("default"))) __attribute__((used))
#else
  #define KANTI_FLUTTER_API
#endif

typedef void (*kanti_flutter_chunk_cb)(const int16_t *pcm, int32_t count);

KANTI_FLUTTER_API int32_t kanti_sample_rate(void);
KANTI_FLUTTER_API uint32_t kanti_default_seed(void);
KANTI_FLUTTER_API int32_t kanti_init(void);
KANTI_FLUTTER_API int32_t kanti_say_pcm(
    const char *text,
    uint32_t seed,
    int16_t **out_pcm,
    int32_t *out_samples
);
KANTI_FLUTTER_API int32_t kanti_say_wav(
    const char *text,
    uint32_t seed,
    uint8_t **out_wav,
    int32_t *out_bytes
);
KANTI_FLUTTER_API int32_t kanti_stream(
    const char *text,
    uint32_t seed,
    kanti_flutter_chunk_cb cb
);
KANTI_FLUTTER_API void *kanti_alloc(size_t bytes);
KANTI_FLUTTER_API void kanti_free(void *ptr);

#ifdef __cplusplus
}
#endif

#endif /* KANTI_FLUTTER_FFI_H */
