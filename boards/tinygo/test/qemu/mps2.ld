/* Arm MPS2 board with a Cortex-M4 (qemu-system-arm -machine mps2-an386). */
MEMORY
{
    FLASH_TEXT (rw) : ORIGIN = 0x00000000, LENGTH = 4M
    RAM (xrw)       : ORIGIN = 0x20000000, LENGTH = 1M
}
_stack_size = 16K;
INCLUDE "targets/arm.ld"
