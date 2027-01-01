/*
 * Compile unchanged engine/kt.c with IEEE 754 FP contraction disabled
 * so SwiftPM packages stay free of .unsafeFlags while keeping sample-exact output.
 */
#pragma STDC FP_CONTRACT OFF
#include "engine/kt.c"
#include "engine/kt_long.h"

int ckanti_say(const char *text, uint32_t seed, kt_sink out, void *user) {
    return kt_say_long(text, seed, out, user);
}
