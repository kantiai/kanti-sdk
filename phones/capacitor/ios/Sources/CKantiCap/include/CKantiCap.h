#ifndef CKANTI_CAP_H
#define CKANTI_CAP_H

#include <stdint.h>

typedef void (*kt_sink)(const int16_t *pcm, int n, void *user);
void kt_init(void);
void kt_speed(float speed);
int kt_say(const char *text, uint32_t seed, kt_sink out, void *user);
/* kt_say() for a text of any length */
int ckanti_say(const char *text, uint32_t seed, kt_sink out, void *user);

#endif
