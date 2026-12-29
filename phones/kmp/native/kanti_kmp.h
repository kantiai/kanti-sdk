#ifndef KANTI_KMP_H
#define KANTI_KMP_H

#include <stdint.h>

typedef void (*kt_sink)(const int16_t *pcm, int n, void *user);
void kt_init(void);
int kt_say(const char *text, uint32_t seed, kt_sink out, void *user);

#endif
