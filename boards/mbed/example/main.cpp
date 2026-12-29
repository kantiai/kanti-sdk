#include "KantiTTS.h"
#include <cstdio>

static int meter(const int16_t *p, size_t n, void *ctx) {
    auto& blocks = *static_cast<unsigned *>(ctx);
    ++blocks;
    return 0;
}

int main() {
    unsigned blocks = 0;
    auto r = KantiTTS::stream("Hello, I am Kanti.", meter, &blocks);
    printf("%u blocks, %u samples\n", blocks, (unsigned)r.count);
    return r.status;
}
