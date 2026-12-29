APPLICATION = hello_kanti
BOARD ?= rpi-pico-2-arm
EXTERNAL_MODULE_DIRS += $(abspath ../kanti_tts)
USEMODULE += kanti_tts
CFLAGS += -DTHREAD_STACKSIZE_MAIN=12288
include $(RIOTBASE)/Makefile.include
