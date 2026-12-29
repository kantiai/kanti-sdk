CC ?= cc
UNAME_S := $(shell uname -s)

JAVA17_HOME ?= $(shell if [ -d /opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home ]; then echo /opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home; elif [ -n "$${JAVA_HOME:-}" ]; then echo "$${JAVA_HOME}"; else dirname "$$(dirname "$$(readlink -f "$$(command -v javac)" 2>/dev/null || command -v javac)")"; fi)
JAVA22_HOME ?= $(shell if [ -d /opt/homebrew/opt/openjdk/libexec/openjdk.jdk/Contents/Home ]; then echo /opt/homebrew/opt/openjdk/libexec/openjdk.jdk/Contents/Home; elif [ -n "$${JAVA_HOME:-}" ]; then echo "$${JAVA_HOME}"; else dirname "$$(dirname "$$(readlink -f "$$(command -v javac)" 2>/dev/null || command -v javac)")"; fi)

ifeq ($(UNAME_S),Darwin)
  JNI_OS = darwin
  JNI_LIB = build/libkanti_jni.dylib
  LIBKANTI = ../c/build/libkanti.dylib
  SHARED_FLAGS = -dynamiclib
else
  JNI_OS = linux
  JNI_LIB = build/libkanti_jni.so
  LIBKANTI = ../c/build/libkanti.so
  SHARED_FLAGS = -shared
endif

SRCS = native/kanti_jni.c ../c/src/kanti_lib.c ../engine/kt.c ../engine/g2p.c
CFLAGS_KANTI = -O3 -std=c99 -ffp-contract=off -fPIC -I../c/include -I../engine '-DKT_WEIGHTS="kt_weights.h"'

.PHONY: all test test-jni test-ffm example clean

all: $(JNI_LIB) build/.classes.stamp

build:
	mkdir -p build/classes build/ffm-classes build/test-classes

$(JNI_LIB): $(SRCS) | build
	$(CC) $(CFLAGS_KANTI) -I"$(JAVA17_HOME)/include" -I"$(JAVA17_HOME)/include/$(JNI_OS)" $(SHARED_FLAGS) $(SRCS) -lm -lpthread -o $@

build/.classes.stamp: src/main/java/com/kantiai/kanti/*.java | build
	"$(JAVA17_HOME)/bin/javac" --release 8 -d build/classes src/main/java/com/kantiai/kanti/*.java
	touch $@

test-jni: $(JNI_LIB) build/.classes.stamp
	"$(JAVA17_HOME)/bin/javac" -cp build/classes -d build/test-classes test/TestKantiJni.java
	"$(JAVA17_HOME)/bin/java" -Djava.library.path=build -cp build/classes:build/test-classes TestKantiJni ../test/sentences.txt ../test/expected.txt

test-ffm: build/.classes.stamp
	$(MAKE) -C ../c all
	"$(JAVA22_HOME)/bin/javac" -cp build/classes -d build/ffm-classes ffm/com/kantiai/kanti/KantiFFM.java
	"$(JAVA22_HOME)/bin/javac" -cp build/classes:build/ffm-classes -d build/test-classes test/TestKantiFfm.java
	"$(JAVA22_HOME)/bin/java" --enable-native-access=ALL-UNNAMED -cp build/classes:build/ffm-classes:build/test-classes TestKantiFfm "$(LIBKANTI)" ../test/sentences.txt ../test/expected.txt

example: $(JNI_LIB) build/.classes.stamp
	"$(JAVA17_HOME)/bin/javac" -cp build/classes -d build/test-classes example/SayExample.java
	"$(JAVA17_HOME)/bin/java" -Djava.library.path=build -cp build/classes:build/test-classes SayExample "Your coffee is ready." build/kanti.wav

test: test-jni test-ffm

clean:
	rm -rf build target
