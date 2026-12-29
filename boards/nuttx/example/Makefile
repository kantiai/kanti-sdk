include $(APPDIR)/Make.defs
PROGNAME = kanti
PRIORITY = SCHED_PRIORITY_DEFAULT
STACKSIZE = 12288
MODULE = $(CONFIG_EXAMPLES_KANTI)
MAINSRC = hello.c
CSRCS = ../src/kanti.c ../src/voice.c ../src/engine/g2p.c
CFLAGS += -I$(CURDIR)/../src -ffp-contract=off -fno-fast-math -fwrapv -fno-strict-aliasing
include $(APPDIR)/Application.mk
