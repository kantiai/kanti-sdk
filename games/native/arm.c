#include <string.h>
void __aeabi_memclr8(void *d, size_t n) { memset(d,0,n); }
void __aeabi_memcpy8(void *d, const void *s, size_t n) { memcpy(d,s,n); }
