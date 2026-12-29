CC ?= cc
LUA ?= lua
LUA_CFLAGS ?= $(shell pkg-config --cflags lua 2>/dev/null || echo "-I/opt/homebrew/include/lua -I/usr/include/lua5.4")
UNAME_S := $(shell uname -s)

ifeq ($(UNAME_S),Darwin)
  SO_FLAGS = -bundle -undefined dynamic_lookup
else
  SO_FLAGS = -shared
endif

SRCS = src/kanti_lua.c ../c/src/kanti_lib.c ../engine/kt.c ../engine/g2p.c
CFLAGS_KANTI = -O3 -std=c99 -ffp-contract=off -fPIC -I../c/include -I../engine '-DKT_WEIGHTS="kt_weights.h"'

.PHONY: all test example clean

all: kanti_tts.so

kanti_tts.so: $(SRCS) ../c/include/kanti.h ../engine/kt.h
	$(CC) $(CFLAGS_KANTI) $(LUA_CFLAGS) $(SO_FLAGS) $(SRCS) -lm -lpthread -o $@

example: kanti_tts.so
	LUA_CPATH="./?.so;;" $(LUA) example/say.lua "Your coffee is ready." kanti.wav

test: kanti_tts.so
	LUA_CPATH="./?.so;;" $(LUA) test/test_kanti.lua ../test/sentences.txt ../test/expected.txt

clean:
	rm -f kanti_tts.so kanti.wav
