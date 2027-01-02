/* The names the ARM compiler uses for memory calls on 32-bit Android, without a C library. */
#include <string.h>
#undef memcpy
#undef memset
#define SAME(n) \
void __aeabi_memclr##n(void *d, size_t c) { memset(d, 0, c); } \
void __aeabi_memset##n(void *d, size_t c, int v) { memset(d, v, c); } \
void __aeabi_memcpy##n(void *d, const void *s, size_t c) { memcpy(d, s, c); } \
void __aeabi_memmove##n(void *d, const void *s, size_t c) { memmove(d, s, c); }
SAME()
SAME(4)
SAME(8)
