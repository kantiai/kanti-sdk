//go:build cortexm && (rp2350 || mimxrt1062 || stm32h7 || kanti_fpu)

package kantitts

// These chips have a floating point unit. TinyGo leaves it off, and the voice is several times faster with it.

/*
#cgo CFLAGS: -mfloat-abi=softfp -mfpu=fpv4-sp-d16
#include <stdint.h>
static inline void kanti_fpu_on(void) {
    *(volatile uint32_t *)0xE000ED88 |= 0xF << 20;
    __asm__ volatile("dsb\n\tisb");
}
*/
import "C"

func init() { C.kanti_fpu_on() }
