#pragma once
/* For libraries without a C library of their own: the program that loads them has one. Weak, so a program without getauxval still starts. */
extern unsigned long getauxval(unsigned long type) __attribute__((weak));
static inline unsigned long kt_auxval(unsigned long type) { return getauxval ? getauxval(type) : 0; }
#define getauxval kt_auxval
