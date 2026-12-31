/* The functions that Rust's compiler support does not bring. Weak, so that a C library wins. */
#include "string.h"

__attribute__((weak)) void *memchr(const void *s, int c, size_t n) {
    const unsigned char *a = s;
    for (; n--; ++a) if (*a == (unsigned char)c) return (void *)a;
    return 0;
}
__attribute__((weak)) int strcmp(const char *a, const char *b) {
    while (*a && *a == *b) ++a, ++b;
    return (unsigned char)*a - (unsigned char)*b;
}
