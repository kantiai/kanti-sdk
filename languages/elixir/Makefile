CC ?= cc
ERL ?= erl
ERL_INCLUDE ?= $(shell $(ERL) -noshell -eval 'io:format("~s/erts-~s/include", [code:root_dir(), erlang:system_info(version)]).' -s init stop)
UNAME_S := $(shell uname -s)

ifeq ($(UNAME_S),Darwin)
  NIF_FLAGS = -bundle -undefined dynamic_lookup
else
  NIF_FLAGS = -shared
endif

VENDOR_DIR = c_src/vendor
ifneq ($(wildcard $(VENDOR_DIR)/kt.c),)
  SRCS = c_src/kanti_nif.c $(VENDOR_DIR)/kanti_lib.c $(VENDOR_DIR)/kt.c $(VENDOR_DIR)/g2p.c
  INC_FLAGS = -I"$(ERL_INCLUDE)" -I$(VENDOR_DIR)
else
  SRCS = c_src/kanti_nif.c ../c/src/kanti_lib.c ../engine/kt.c ../engine/g2p.c
  INC_FLAGS = -I"$(ERL_INCLUDE)" -I../c/include -I../engine
endif
CFLAGS_KANTI = -O3 -std=c99 -ffp-contract=off -fPIC $(INC_FLAGS) '-DKT_WEIGHTS="kt_weights.h"'

.PHONY: all test example clean

all: priv/kanti_nif.so

priv:
	mkdir -p priv

priv/kanti_nif.so: $(SRCS) | priv
	$(CC) $(CFLAGS_KANTI) $(NIF_FLAGS) $(SRCS) -lm -lpthread -o $@

example: priv/kanti_nif.so
	elixir -r lib/kanti_tts.ex example/say.exs "Your coffee is ready." kanti.wav

test: priv/kanti_nif.so
	elixir -r lib/kanti_tts.ex test/test_kanti.exs ../test/sentences.txt ../test/expected.txt

clean:
	rm -rf priv _build kanti.wav
