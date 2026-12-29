#include <stdio.h>
#include "kanti.h"
static int write_pcm(const int16_t *p, size_t n, void *file) {
    return fwrite(p, sizeof(*p), n, (FILE *)file) != n;
}
int main(int argc, char **argv) {
    if (argc < 2) return 1;
    FILE *out = fopen(argv[1], "wb");
    if (!out) return 1;
    kanti_result r = kanti_stream("Hello, I am Kanti.", KANTI_SEED, write_pcm, out);
    return fclose(out) != 0 || r.status != KANTI_OK;
}
