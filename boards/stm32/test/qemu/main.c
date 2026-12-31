/* Speaks the 50 reference sentences on an emulated Cortex-M7 and compares every sample.
 * It needs no C library and no board support package. */
#include "kanti.h"
#include "sentences.h"

extern uint32_t _sidata, _sdata, _edata, _sbss, _ebss, _stack;

void *memcpy(void *d, const void *s, size_t n) { char *a = d; const char *b = s; while (n--) *a++ = *b++; return d; }
void *memmove(void *d, const void *s, size_t n) {
    char *a = d; const char *b = s;
    if (a < b) while (n--) *a++ = *b++;
    else while (n--) a[n] = b[n];
    return d;
}
void *memset(void *d, int c, size_t n) { char *a = d; while (n--) *a++ = (char)c; return d; }
int memcmp(const void *x, const void *y, size_t n) {
    const unsigned char *a = x, *b = y;
    for (; n--; ++a, ++b) if (*a != *b) return *a - *b;
    return 0;
}
void *memchr(const void *s, int c, size_t n) {
    const unsigned char *a = s;
    for (; n--; ++a) if (*a == (unsigned char)c) return (void *)a;
    return 0;
}
size_t strlen(const char *s) { size_t n = 0; while (s[n]) ++n; return n; }
int strcmp(const char *a, const char *b) { while (*a && *a == *b) ++a, ++b; return (unsigned char)*a - (unsigned char)*b; }
void __aeabi_memcpy(void *d, const void *s, size_t n) { memcpy(d, s, n); }
void __aeabi_memcpy4(void *d, const void *s, size_t n) { memcpy(d, s, n); }
void __aeabi_memclr(void *d, size_t n) { memset(d, 0, n); }
void __aeabi_memclr4(void *d, size_t n) { memset(d, 0, n); }

static void host(int op, const void *arg) {
    register int r0 __asm__("r0") = op;
    register const void *r1 __asm__("r1") = arg;
    __asm__ volatile("bkpt 0xab" : "+r"(r0) : "r"(r1) : "memory");
}
static void print(const char *s) { host(4, s); }
static void number(unsigned n) {
    char b[12], *p = b + 11;
    *p = 0;
    do *--p = (char)('0' + n % 10); while (n /= 10);
    print(p);
}

static uint32_t hash;
static int check(const int16_t *pcm, size_t n, void *user) {
    (void)user;
    for (size_t i = 0; i < n; ++i) {
        uint16_t x = (uint16_t)pcm[i];
        hash = (hash ^ (x & 255)) * 16777619u;
        hash = (hash ^ (x >> 8)) * 16777619u;
    }
    return 0;
}

int main(void) {
    unsigned match = 0, spoken = 0;
    for (unsigned i = PART; i < 50; i += PARTS, ++spoken) {
        hash = 2166136261u;
        kanti_result r = kanti_stream(sentences[i], KANTI_SEED, check, 0);
        match += r.status == KANTI_OK && r.count == expected[i].samples && hash == expected[i].hash;
    }
    number(match); print(" of "); number(spoken); print(" sentences match, sample for sample\n");
    host(0x18, (void *)0x20026);
    for (;;) { }
}

__attribute__((naked, noreturn)) void reset(void) { __asm__ volatile("ldr r0, =_stack\n\tmov sp, r0\n\tb start"); }
__attribute__((used, noreturn)) void start(void) {
    memcpy(&_sdata, &_sidata, (size_t)((char *)&_edata - (char *)&_sdata));
    memset(&_sbss, 0, (size_t)((char *)&_ebss - (char *)&_sbss));
    *(volatile uint32_t *)0xE000ED88 |= 0xF << 20; /* floating point unit on */
    __asm__ volatile("dsb\n\tisb");
    main();
    for (;;) { }
}
static void fault(void) { print("fault\n"); host(0x18, 0); for (;;) { } }
__attribute__((section(".vectors"), used)) void *const vectors[] = {&_stack, reset, fault, fault, fault, fault, fault};
