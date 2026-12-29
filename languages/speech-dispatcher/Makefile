CC ?= cc
PREFIX ?= /usr/local
MODULE_DIR ?= /usr/lib/speech-dispatcher-modules
CONF_DIR ?= /etc/speech-dispatcher/modules

SRCS = sd_kanti.c ../c/src/kanti_lib.c ../engine/kt.c ../engine/g2p.c
CFLAGS_KANTI = -O3 -std=c99 -ffp-contract=off -I../c/include -I../engine '-DKT_WEIGHTS="kt_weights.h"'

.PHONY: all test install clean

all: sd_kanti

sd_kanti: $(SRCS) ../c/include/kanti.h ../engine/kt.h
	$(CC) $(CFLAGS_KANTI) $(SRCS) -lm -lpthread -o $@

test: sd_kanti
	python3 test/test_sd_kanti.py ./sd_kanti ../test/sentences.txt ../test/expected.txt

install: sd_kanti
	install -d "$(DESTDIR)$(MODULE_DIR)" "$(DESTDIR)$(CONF_DIR)"
	install -m 755 sd_kanti "$(DESTDIR)$(MODULE_DIR)/sd_kanti"
	install -m 644 kanti.conf "$(DESTDIR)$(CONF_DIR)/kanti.conf"

clean:
	rm -f sd_kanti
