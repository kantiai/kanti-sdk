#ifndef CKANTI_H
#define CKANTI_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#define CKANTI_SAMPLE_RATE 24000
#define CKANTI_DEFAULT_SEED 0x5EED1234u
#define CKANTI_HOP 192

typedef void (*kt_sink)(const int16_t *pcm, int n, void *user);

void kt_init(void);
void kt_speed(float speed);
int kt_say(const char *text, uint32_t seed, kt_sink out, void *user);
/* kt_say() for a text of any length */
int ckanti_say(const char *text, uint32_t seed, kt_sink out, void *user);
int kt_ids(const uint8_t *ids, int n, uint32_t seed, kt_sink out, void *user);

#ifdef __cplusplus
}
#endif

#endif /* CKANTI_H */
