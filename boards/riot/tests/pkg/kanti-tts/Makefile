include ../Makefile.pkg_common

# The voice needs about 270 KB of RAM.
BOARD_WHITELIST := \
    native32 \
    native64 \
    nucleo-h723zg \
    rpi-pico-2-arm \
    rpi-pico-2-riscv \
    #

USEPKG += kanti-tts
USEMODULE += embunit

# The voice needs a 12 KB stack. The native boards bring a larger one, which the host's signals need.
ifeq (,$(filter native%,$(BOARD)))
  CFLAGS += -DTHREAD_STACKSIZE_MAIN=16384
endif

include $(RIOTBASE)/Makefile.include
