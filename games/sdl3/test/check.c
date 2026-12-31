/* The C header with the real SDL3: 50 lines through a stream, blank text. */
#include "../kanti_sdl3.h"
#include <stdio.h>

int main(int argc, char **argv)
{
    if (argc != 3) return 9;
    FILE *text = fopen(argv[1], "r"), *want = fopen(argv[2], "r");
    if (!text || !want) return 9;
    char line[512];
    unsigned i = 0, id, n, sum;
    SDL_AudioStream *s = SDL_CreateAudioStream(&Kanti_Spec, &Kanti_Spec);
    while (fgets(line, sizeof line, text)) {
        char *end = SDL_strpbrk(line, "\r\n");
        if (end) *end = 0;
        if (!Kanti_Say(s, line, 0)) return 1;
        uint32_t h = 2166136261u;
        unsigned count = 0;
        uint8_t block[4096];
        int got;
        while ((got = SDL_GetAudioStreamData(s, block, sizeof block)) > 0) {
            for (int k = 0; k < got; k++) h = (h ^ block[k])*16777619u;
            count += got/2;
        }
        if (fscanf(want, "%u %u %u", &id, &n, &sum) != 3 || id != ++i || n != count || h != sum) {
            printf("line %u differs\n", i);
            return 1;
        }
    }
    if (i != 50 || Kanti_Say(s, " ", 0) || Kanti_Say(s, NULL, 0) || Kanti_Say(NULL, "Hello", 0)) return 3;
    int v = SDL_GetVersion();
    printf("SDL %d.%d.%d, C: 50/50, blank text\n", SDL_VERSIONNUM_MAJOR(v), SDL_VERSIONNUM_MINOR(v), SDL_VERSIONNUM_MICRO(v));
    return 0;
}
