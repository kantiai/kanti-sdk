/* Writes test/speed.txt: line, speed, sample count and checksum, straight from the engine.
 * cc -O2 -ffp-contract=off -fno-fast-math '-DKT_WEIGHTS="kt_weights.h"' -Iengine test/speed.c engine/kt.c engine/g2p.c -lm -o speed && ./speed < test/sentences.txt > test/speed.txt */
#include <stdio.h>
#include <string.h>
#include "kt.h"
static unsigned hash;
static void add(const int16_t *pcm, int n, void *user) {
    (void)user;
    for (int i = 0; i < n; i++) {
        hash = (hash ^ (pcm[i] & 255)) * 16777619u;
        hash = (hash ^ (pcm[i] >> 8 & 255)) * 16777619u;
    }
}
int main(void) {
    static const float speeds[] = {0.5f, 0.75f, 1.25f, 1.5f, 2.0f};
    char s[4096];
    for (int line = 1; line <= 10 && fgets(s, sizeof s, stdin); line++) {
        s[strcspn(s, "\r\n")] = 0;
        for (int i = 0; i < 5; i++) {
            hash = 2166136261u;
            kt_speed(speeds[i]);
            int n = kt_say(s, 0x5eed1234, add, 0);
            printf("%d %g %d %u\n", line, speeds[i], n, hash);
        }
    }
    return 0;
}
