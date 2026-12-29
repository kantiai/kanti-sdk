CC ?= cc
CXX ?= c++

CFLAGS_KANTI = -O3 -std=c99 -ffp-contract=off -fno-fast-math -I../core/native -I../engine '-DKT_WEIGHTS="kt_weights.h"'
CXXFLAGS_KANTI = -O3 -std=c++17 -Isrc -I../core/native

.PHONY: all test clean

all: build/proof

build:
	mkdir -p build

build/kanti_engine.o: ../engine/kt.c ../engine/g2p.c ../core/native/kanti_lib.c | build
	$(CC) $(CFLAGS_KANTI) -c ../engine/kt.c -o build/kt.o
	$(CC) $(CFLAGS_KANTI) -c ../engine/g2p.c -o build/g2p.o
	$(CC) $(CFLAGS_KANTI) -c ../core/native/kanti_lib.c -o build/kanti_lib.o
	touch $@

build/proof: build/kanti_engine.o src/ofxKanti.cpp src/ofxKanti.h test/proof.cpp
	$(CXX) $(CXXFLAGS_KANTI) src/ofxKanti.cpp test/proof.cpp build/kt.o build/g2p.o build/kanti_lib.o -lpthread -o $@

test: build/proof
	./build/proof ../test/sentences.txt ../test/expected.txt

clean:
	rm -rf build
