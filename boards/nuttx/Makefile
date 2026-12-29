CC ?= cc
AR ?= ar
OBJECTS = voice.o kanti.o words.o
FLAGS = -std=gnu99 -O2 -fno-fast-math -ffp-contract=off -fwrapv -fno-strict-aliasing -Isrc '-DKT_WEIGHTS="kt_weights.h"'

all: libkanti.a
libkanti.a: $(OBJECTS)
	$(AR) rcs $@ $^
words.o: src/engine/g2p.c
	$(CC) $(CPPFLAGS) $(CFLAGS) $(FLAGS) -MMD -c $< -o $@
%.o: src/%.c
	$(CC) $(CPPFLAGS) $(CFLAGS) $(FLAGS) -MMD -c $< -o $@
-include $(OBJECTS:.o=.d)
clean:
	rm -f $(OBJECTS) $(OBJECTS:.o=.d) libkanti.a
.PHONY: all clean
