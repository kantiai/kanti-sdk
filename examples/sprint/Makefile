ENGINE = ../../engine
CFLAGS ?= -O3
SOURCES = run.c $(ENGINE)/kt.c $(ENGINE)/g2p.c
.PHONY: run
run:
	mkdir -p build
	$(CC) $(CFLAGS) -std=c99 -ffp-contract=off -I$(ENGINE) '-DKT_WEIGHTS="kt_weights.h"' $(SOURCES) -lm -o build/sprint
	./build/sprint
