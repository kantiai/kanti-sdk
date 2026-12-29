/* WebAssembly bridge for Kanti Tiny (used by Go wazero backend when CGO_ENABLED=0). */
#include "kt.h"
#include <stdint.h>
#include <stdlib.h>

__attribute__((import_module("env"), import_name("kanti_host_chunk")))
extern int kanti_host_chunk(const int16_t *pcm, int n);

static int g_aborted = 0;
static int g_emitted = 0;
static int g_inited = 0;

static void wasm_sink(const int16_t *pcm, int n, void *user) {
    (void)user;
    if (g_aborted || n <= 0) return;
    if (kanti_host_chunk(pcm, n) != 0) {
        g_aborted = 1;
        return;
    }
    g_emitted += n;
}

__attribute__((export_name("kanti_wasm_init")))
void kanti_wasm_init(void) {
    if (!g_inited) {
        kt_init();
        g_inited = 1;
    }
}

__attribute__((export_name("kanti_wasm_alloc")))
void *kanti_wasm_alloc(size_t n) {
    return malloc(n);
}

__attribute__((export_name("kanti_wasm_free")))
void kanti_wasm_free(void *p) {
    free(p);
}

__attribute__((export_name("kanti_wasm_stream")))
int kanti_wasm_stream(const char *text, uint32_t seed) {
    if (!g_inited) {
        kt_init();
        g_inited = 1;
    }
    g_aborted = 0;
    g_emitted = 0;
    int r = kt_say(text, seed ? seed : 0x5EED1234u, wasm_sink, NULL);
    if (g_aborted) return -5;
    if (r <= 0) return -3;
    return g_emitted;
}
