CC ?= cc
UNAME_S := $(shell uname -s)

ifeq ($(UNAME_S),Darwin)
  LIB_EXT = dylib
  SHARED_FLAGS = -dynamiclib
else
  LIB_EXT = so
  SHARED_FLAGS = -shared
endif

BUILD_DIR = build
LIB = $(BUILD_DIR)/libkanti.$(LIB_EXT)
CLI = $(BUILD_DIR)/kanti-tts

CFLAGS_KANTI = -O3 -std=c99 -ffp-contract=off -fno-fast-math -fPIC -I../../engine -I. '-DKT_WEIGHTS="kt_weights.h"'
ENGINE_SRCS = ../../engine/kt.c ../../engine/g2p.c

.PHONY: all lib cli test clean

all: lib cli

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

lib: $(LIB)

$(LIB): kanti_lib.c kanti_lib.h $(ENGINE_SRCS) | $(BUILD_DIR)
	(cd ../.. && shasum -a 256 -c SHA256SUMS >/dev/null)
	$(CC) $(CFLAGS_KANTI) $(SHARED_FLAGS) kanti_lib.c $(ENGINE_SRCS) -lpthread -o $@

cli: $(CLI)

$(CLI): kanti_cli.c kanti_lib.c kanti_lib.h $(ENGINE_SRCS) | $(BUILD_DIR)
	(cd ../.. && shasum -a 256 -c SHA256SUMS >/dev/null)
	$(CC) $(CFLAGS_KANTI) kanti_cli.c kanti_lib.c $(ENGINE_SRCS) -lpthread -o $@

test: all
	./$(CLI) --lines ../../test/sentences.txt > $(BUILD_DIR)/got.txt
	cmp $(BUILD_DIR)/got.txt ../../test/expected.txt && echo "PASS core/native: 50 of 50 sentences match, sample for sample"

clean:
	rm -rf $(BUILD_DIR)
