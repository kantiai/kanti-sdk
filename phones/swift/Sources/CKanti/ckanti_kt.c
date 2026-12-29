/*
 * Compile unchanged engine/kt.c with IEEE 754 FP contraction disabled
 * so SwiftPM packages stay free of .unsafeFlags while keeping sample-exact output.
 */
#pragma STDC FP_CONTRACT OFF
#include "engine/kt.c"
