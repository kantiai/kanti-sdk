CC ?= cc
AR ?= ar
PREFIX ?= /usr/local
VERSION = 1.1.0
ABI_VERSION = 1

UNAME_S := $(shell uname -s)
ENGINE_DIR = ../engine
SRCS = src/kanti_lib.c $(ENGINE_DIR)/kt.c $(ENGINE_DIR)/g2p.c
OBJS = build/kanti_lib.o build/kt.o build/g2p.o

CFLAGS_BASE = -O3 -std=c99 -ffp-contract=off -fPIC -fvisibility=hidden -ffile-prefix-map=$(CURDIR)/..=. \
              -Iinclude -I$(ENGINE_DIR) '-DKT_WEIGHTS="kt_weights.h"'
LDFLAGS_LIBS = -lm -lpthread

ifeq ($(UNAME_S),Darwin)
  SHARED_LIB = build/libkanti.$(VERSION).dylib
  SONAME_LINK = build/libkanti.$(ABI_VERSION).dylib
  DEVEL_LINK = build/libkanti.dylib
  SHARED_FLAGS = -dynamiclib -install_name @rpath/libkanti.$(ABI_VERSION).dylib \
                 -Wl,-headerpad_max_install_names \
                 -current_version $(VERSION) -compatibility_version $(ABI_VERSION).0.0
  RPATH_FLAG = -Wl,-rpath,@executable_path/build
else
  SHARED_LIB = build/libkanti.so.$(VERSION)
  SONAME_LINK = build/libkanti.so.$(ABI_VERSION)
  DEVEL_LINK = build/libkanti.so
  SHARED_FLAGS = -shared -Wl,-soname,libkanti.so.$(ABI_VERSION)
  RPATH_FLAG = -Wl,-rpath,'$$ORIGIN/build'
endif

STATIC_LIB = build/libkanti.a

.PHONY: all test example install clean pkgconfig

all: $(SHARED_LIB) $(SONAME_LINK) $(DEVEL_LINK) $(STATIC_LIB) kanti.pc

build:
	mkdir -p build

build/kanti_lib.o: src/kanti_lib.c include/kanti.h $(ENGINE_DIR)/kt.h | build
	$(CC) $(CFLAGS_BASE) $(CFLAGS) -c src/kanti_lib.c -o $@

build/kt.o: $(ENGINE_DIR)/kt.c $(ENGINE_DIR)/kt.h $(ENGINE_DIR)/kt_weights.h $(ENGINE_DIR)/kt_fast.inc $(ENGINE_DIR)/kt_math.inc $(ENGINE_DIR)/kt_simd.inc | build
	$(CC) $(CFLAGS_BASE) $(CFLAGS) -c $(ENGINE_DIR)/kt.c -o $@

build/g2p.o: $(ENGINE_DIR)/g2p.c $(ENGINE_DIR)/g2p.h | build
	$(CC) $(CFLAGS_BASE) $(CFLAGS) -c $(ENGINE_DIR)/g2p.c -o $@

$(SHARED_LIB): $(OBJS)
	$(CC) $(SHARED_FLAGS) $(OBJS) $(LDFLAGS_LIBS) -o $@

$(SONAME_LINK): $(SHARED_LIB)
	ln -sf $(notdir $(SHARED_LIB)) $@

$(DEVEL_LINK): $(SONAME_LINK)
	ln -sf $(notdir $(SONAME_LINK)) $@

$(STATIC_LIB): $(OBJS)
	$(AR) rcs $@ $(OBJS)

kanti.pc: cmake/kanti.pc.in
	sed \
	  -e 's|@CMAKE_INSTALL_PREFIX@|$(PREFIX)|g' \
	  -e 's|@CMAKE_INSTALL_LIBDIR@|lib|g' \
	  -e 's|@CMAKE_INSTALL_INCLUDEDIR@|include|g' \
	  -e 's|@PROJECT_VERSION@|$(VERSION)|g' \
	  -e 's|@KANTI_PC_LIBS_PRIVATE@|-lpthread -lm|g' \
	  cmake/kanti.pc.in > $@

kanti_example: example/main.c $(DEVEL_LINK)
	$(CC) -O2 -std=c99 -Iinclude example/main.c -Lbuild -lkanti $(RPATH_FLAG) -o $@

example: kanti_example
	./kanti_example "Hello, I am Kanti." build/example.wav

kanti_test: test/test_kanti.c $(DEVEL_LINK)
	$(CC) -O2 -std=c99 -Iinclude test/test_kanti.c -Lbuild -lkanti -lpthread $(RPATH_FLAG) -o $@

test: kanti_test
	./kanti_test ../test/sentences.txt ../test/expected.txt

install: all
	mkdir -p $(DESTDIR)$(PREFIX)/include $(DESTDIR)$(PREFIX)/lib/pkgconfig $(DESTDIR)$(PREFIX)/share/doc/kanti
	cp include/kanti.h $(DESTDIR)$(PREFIX)/include/
	cp $(SHARED_LIB) $(STATIC_LIB) $(DESTDIR)$(PREFIX)/lib/
	ln -sf $(notdir $(SHARED_LIB)) $(DESTDIR)$(PREFIX)/lib/$(notdir $(SONAME_LINK))
	ln -sf $(notdir $(SONAME_LINK)) $(DESTDIR)$(PREFIX)/lib/$(notdir $(DEVEL_LINK))
ifeq ($(UNAME_S),Darwin)
	install_name_tool -id "$(PREFIX)/lib/$(notdir $(SONAME_LINK))" "$(DESTDIR)$(PREFIX)/lib/$(notdir $(SHARED_LIB))"
	codesign -f -s - "$(DESTDIR)$(PREFIX)/lib/$(notdir $(SHARED_LIB))" >/dev/null 2>&1 || true
endif
	sed 's|^prefix=.*|prefix=$(PREFIX)|' kanti.pc > $(DESTDIR)$(PREFIX)/lib/pkgconfig/kanti.pc
	cp ../LICENSE ../NOTICE ../CMUDICT-LICENSE $(DESTDIR)$(PREFIX)/share/doc/kanti/

clean:
	rm -rf build kanti_test kanti_example kanti.pc
