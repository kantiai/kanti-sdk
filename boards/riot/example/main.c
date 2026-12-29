#include <stdio.h>
#include "kanti.h"
static int count(const int16_t *p, size_t n, void *ctx) {
    (void)p;
    *(size_t *)ctx += n;
    return 0;
}
int main(void) {
    size_t n = 0;
    kanti_result r = kanti_stream("Hello, I am Kanti.", KANTI_SEED, count, &n);
    printf("Kanti %u samples\n", (unsigned)n);
    return r.status;
}
