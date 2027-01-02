/* SPDX-License-Identifier: Apache-2.0
 * The matrix loop of engine/kt_fast.inc for browsers with relaxed SIMD: four inputs a step through the integer dot product.
 * npm/build.sh puts it in front of the part for plain -msimd128. The weights are stored plus 4 or 8, so they are 0 to 15. The dot product
 * is exact for a second operand of at most 7 bits, and two products never leave 16 bits. So the samples are the same to the last bit. */
#include <wasm_simd128.h>
typedef v128_t kf_m4;
#define KF_PLACES(i, v) const vi i = v
#define KF_BIAS 1                                                       /* the sum of the inputs takes the 4 or 8 out again */
#define KF_STEP 4
static inline void kf4_narrow(int8_t *q, v128_t a, v128_t b, v128_t c, v128_t d) { wasm_v128_store(q, wasm_i8x16_narrow_i16x8(wasm_i16x8_narrow_i32x4(a, b), wasm_i16x8_narrow_i32x4(c, d))); }
static void kf4_dot(const uint8_t *w, int x0, int x1, int x2, int x3, int n, int block, int32_t (*d)[16]) {
    const int8_t *x = kf_xq + x0; (void)block;
#define VARS(r) v128_t a##r = wasm_i32x4_splat(0), b##r = a##r, c##r = a##r, e##r = a##r;
#define DOT(a, w, v) a = wasm_i32x4_relaxed_dot_i8x16_i7x16_add(v, w, a);
#define ROW(r, l) { const v128_t v = wasm_i32x4_shuffle(v##r, v##r, l, l, l, l); DOT(a##r, wa, v) DOT(b##r, wb, v) DOT(c##r, wc, v) DOT(e##r, wd, v) }
#define STEP(l) { const v128_t wa = wasm_v128_load(w), wb = wasm_v128_load(w + 16), wc = wasm_v128_load(w + 32), wd = wasm_v128_load(w + 48); w += 64; ROW(0, l) ROW(1, l) ROW(2, l) ROW(3, l) }
#define ROWS const v128_t v0 = wasm_v128_load(x), v1 = wasm_v128_load(x + x1), v2 = wasm_v128_load(x + x2), v3 = wasm_v128_load(x + x3);
#define OUT(r) wasm_v128_store(d[r], a##r); wasm_v128_store(d[r] + 4, b##r); wasm_v128_store(d[r] + 8, c##r); wasm_v128_store(d[r] + 12, e##r);
    VARS(0) VARS(1) VARS(2) VARS(3)
    for (; n > 3; n -= 4, x += 16) { ROWS STEP(0) STEP(1) STEP(2) STEP(3) }
    if (n) { ROWS STEP(0) if (n > 1) STEP(1) if (n > 2) STEP(2) }
    OUT(0) OUT(1) OUT(2) OUT(3)
#undef VARS
#undef DOT
#undef ROW
#undef STEP
#undef ROWS
#undef OUT
}
#define KF_W 4
#define KF_TARGET
#define KF_WIDEN(n) (void)0
#include "kt_simd.inc"
#undef KF_WIDEN
#undef KF_TARGET
#undef KF_W
#define KF(f, ...) kf4_##f(__VA_ARGS__)
static void kf_cpu(void) {}
