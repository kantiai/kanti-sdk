/* The C header with the real raylib: 50 lines, loudness, blank text. */
#include "../kanti_raylib.h"
#include <stdio.h>
#include <stdlib.h>

int main(int argc, char **argv)
{
    if (argc != 3) return 9;
    FILE *text = fopen(argv[1], "r"), *want = fopen(argv[2], "r");
    if (!text || !want) return 9;
    char line[512];
    unsigned i = 0, id, n, sum;
    while (fgets(line, sizeof line, text)) {
        line[strcspn(line, "\r\n")] = 0;
        Wave wave = LoadWaveKanti(line, 0);
        uint32_t h = 2166136261u;
        for (unsigned k = 0; k < wave.frameCount; k++) {
            uint16_t x = (uint16_t)((int16_t *)wave.data)[k];
            h = (h ^ (x & 255))*16777619u;
            h = (h ^ (x >> 8))*16777619u;
        }
        if (fscanf(want, "%u %u %u", &id, &n, &sum) != 3 || id != ++i || n != wave.frameCount || h != sum) {
            printf("line %u differs\n", i);
            return 1;
        }
        float peak = 0;
        for (float t = 0; t < wave.frameCount/24000.0f; t += 0.02f) peak = fmaxf(peak, GetWaveLoudness(wave, t));
        if (peak < 0.2f || GetWaveLoudness(wave, 1000) != 0 || GetWaveLoudness(wave, -1) != 0) return 2;
        UnloadWave(wave);
    }
    SetTraceLogLevel(LOG_NONE);
    if (i != 50 || IsWaveValid(LoadWaveKanti("  ", 0)) || IsWaveValid(LoadWaveKanti(NULL, 0))) return 3;
    printf("raylib %s, C: 50/50, loudness, blank text\n", RAYLIB_VERSION);
    return 0;
}
