#include <zephyr/kernel.h>
#include "kanti.h"
static int meter(const int16_t *p, size_t n, void *ctx) {
    unsigned *blocks = ctx;
    ++*blocks;
    k_yield();
    return 0;
}
int main(void) {
    unsigned blocks = 0;
    kanti_result r = kanti_stream("Hello, I am Kanti.", KANTI_SEED, meter, &blocks);
    printk("Kanti %d, %u samples, %u blocks\n", r.status, (unsigned)r.count, blocks);
    return (int)r.status;
}
