CC ?= cc
SRCS = kanti_server.c ../c/src/kanti_lib.c ../engine/kt.c ../engine/g2p.c
CFLAGS_KANTI = -O3 -std=c99 -ffp-contract=off -I../c/include -I../engine '-DKT_WEIGHTS="kt_weights.h"'

.PHONY: all test clean

all: kanti-server

kanti-server: $(SRCS) page.h ../c/include/kanti.h ../engine/kt.h
	$(CC) $(CFLAGS_KANTI) $(SRCS) -lm -lpthread -o $@

page.h: page.html embed.py
	python3 embed.py

test: kanti-server
	python3 test/test_server.py ./kanti-server ../test/sentences.txt ../test/expected.txt

clean:
	rm -f kanti-server
