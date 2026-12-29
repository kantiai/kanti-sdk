#include <stdio.h>
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"
#include "kanti.h"

static int meter(const int16_t *pcm, size_t n, void *ctx) {
    int *peak = ctx;
    for (size_t i = 0; i < n; ++i) {
        int a = pcm[i] < 0 ? -(int)pcm[i] : pcm[i];
        if (a > *peak) *peak = a;
    }
    return 0;
}
static void worker(void *unused) {
    int peak = 0;
    kanti_result r = kanti_stream("Hello, I am Kanti.", KANTI_SEED, meter, &peak);
    printf("Kanti status %d, %u samples, peak %d\n", r.status, (unsigned)r.count, peak);
    vTaskDelete(NULL);
}
void app_main(void) {
    if (xTaskCreate(worker, "speech", 12288, NULL, 2, NULL) != pdPASS)
        puts("Cannot start speech worker");
}
