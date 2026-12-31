#include <kanti.h>

#include <stdio.h>

int main(void) {
    int16_t *pcm = NULL;
    size_t samples = 0;
    int status = kanti_say("Hello from Conan.", KANTI_DEFAULT_SEED, &pcm, &samples);
    printf("kanti-tts %s: %zu samples\n", kanti_version(), samples);
    kanti_free(pcm);
    return status != KANTI_OK || samples == 0;
}
