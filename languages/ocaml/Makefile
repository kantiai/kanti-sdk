CC ?= cc
OCAMLC ?= ocamlc
OCAML_INC := $(shell $(OCAMLC) -where)
C_DIR = ../c

.PHONY: all test example clean

all: build/kanti.cmo build/kanti_stubs.o

build:
	mkdir -p build

$(C_DIR)/build/libkanti.a:
	$(MAKE) -C $(C_DIR) all

build/kanti_stubs.o: src/kanti_stubs.c $(C_DIR)/include/kanti.h | build
	$(CC) -O3 -fPIC -I"$(OCAML_INC)" -I$(C_DIR)/include -c src/kanti_stubs.c -o $@

build/kanti.cmi: src/kanti.mli | build
	$(OCAMLC) -I build -c -o $@ $<

build/kanti.cmo: src/kanti.ml build/kanti.cmi | build
	$(OCAMLC) -I build -c -o $@ $<

build/test_kanti: build/kanti.cmo build/kanti_stubs.o $(C_DIR)/build/libkanti.a test/test_kanti.ml
	$(OCAMLC) -custom -I build build/kanti.cmo test/test_kanti.ml build/kanti_stubs.o $(C_DIR)/build/libkanti.a -cclib -lm -cclib -lpthread -o $@

build/say_example: build/kanti.cmo build/kanti_stubs.o $(C_DIR)/build/libkanti.a example/say.ml
	$(OCAMLC) -custom -I build build/kanti.cmo example/say.ml build/kanti_stubs.o $(C_DIR)/build/libkanti.a -cclib -lm -cclib -lpthread -o $@

test: build/test_kanti
	./build/test_kanti ../test/sentences.txt ../test/expected.txt

example: build/say_example
	./build/say_example "Your coffee is ready." build/kanti.wav

clean:
	rm -rf build kanti.wav
