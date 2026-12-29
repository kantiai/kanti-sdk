RUBY ?= ruby
DLEXT := $(shell $(RUBY) -rrbconfig -e 'print RbConfig::CONFIG["DLEXT"]')

.PHONY: all test example clean

all: lib/kanti_tts/kanti_tts_native.$(DLEXT)

lib/kanti_tts/kanti_tts_native.$(DLEXT): ext/kanti_tts/kanti_tts.c ext/kanti_tts/extconf.rb ../c/src/kanti_lib.c ../engine/kt.c ../engine/g2p.c
	cd ext/kanti_tts && $(RUBY) extconf.rb && $(MAKE)
	mkdir -p lib/kanti_tts
	cp ext/kanti_tts/kanti_tts_native.$(DLEXT) lib/kanti_tts/

example: all
	$(RUBY) example/say.rb "Your coffee is ready." kanti.wav

test: all
	$(RUBY) test/test_kanti.rb ../test/sentences.txt ../test/expected.txt

gem:
	mkdir -p ext/kanti_tts/vendor
	cp ../c/include/kanti.h ../c/src/kanti_lib.c ../engine/*.c ../engine/*.h ../engine/*.inc ext/kanti_tts/vendor/
	gem build kanti-tts.gemspec
	rm -rf ext/kanti_tts/vendor

clean:
	$(MAKE) -C ext/kanti_tts clean 2>/dev/null || true
	rm -f ext/kanti_tts/Makefile ext/kanti_tts/*.bundle ext/kanti_tts/*.so lib/kanti_tts/kanti_tts_native.* kanti.wav
