#include "string.h"
#include <stdint.h>
#undef memcpy
#undef memset
typedef unsigned char byte;
void *memcpy(void *dest, const void *src, size_t n) {
    byte *d = dest;
    const byte *s = src;
    while (n--) *d++ = *s++;
    return dest;
}
void *memmove(void *dest, const void *src, size_t n) {
    byte *d = dest;
    const byte *s = src;
    if ((uintptr_t)d <= (uintptr_t)s) return memcpy(d, s, n);
    while (n) { --n; d[n] = s[n]; }
    return dest;
}
void *memset(void *dest, int c, size_t n) {
    byte *d = dest;
    while (n--) *d++ = (byte)c;
    return dest;
}
int memcmp(const void *a, const void *b, size_t n) {
    const byte *p = a, *q = b;
    for (size_t i = 0; i < n; i++) if (p[i] != q[i]) return p[i] - q[i];
    return 0;
}
void *memchr(const void *a, int c, size_t n) {
    const byte *p = a;
    for (size_t i = 0; i < n; i++) if (p[i] == (byte)c) return (void *)(p + i);
    return NULL;
}
size_t strlen(const char *s) {
    size_t n = 0;
    while (s[n]) n++;
    return n;
}
int strcmp(const char *a, const char *b) {
    while (*a && *a == *b) { ++a; ++b; }
    return (byte)*a - (byte)*b;
}
