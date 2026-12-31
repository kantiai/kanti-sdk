/* The whole engine and voice as one C file. Keep the engine files and voice.c on the include path. */
#if defined(__clang__)
#pragma STDC FP_CONTRACT OFF
#elif defined(__GNUC__)
#pragma GCC optimize ("fp-contract=off")
#endif
#define KT_WEIGHTS "kt_weights.h"
#include "kt.c"
#include "g2p.c"
#include "voice.c"
