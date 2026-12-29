.PHONY: sync verify c cpp rust lua ruby java perl server speech-dispatcher systems clean

sync:
	./engine/sync.sh

verify:
	./scripts/verify-repo.sh
	python3 packaging/test_manifests.py

c:
	$(MAKE) -C c test
	./c/test/check_symbols.sh c/build/libkanti.1.0.0.dylib || true

cpp:
	$(MAKE) -C cpp test

rust:
	cargo test --manifest-path rust/Cargo.toml

lua:
	$(MAKE) -C lua test

ruby:
	$(MAKE) -C ruby test

java:
	$(MAKE) -C java test

perl:
	cd perl && perl Makefile.PL && $(MAKE) test

server:
	$(MAKE) -C server test

speech-dispatcher:
	$(MAKE) -C speech-dispatcher test

systems:
	python3 home-assistant/test/test_wyoming.py home-assistant/kanti_wyoming.py c/build/libkanti.dylib test/sentences.txt test/expected.txt
	python3 nvda/test/test_nvda.py c/build/libkanti.dylib test/sentences.txt test/expected.txt
	python3 mcp-server/test/test_mcp.py mcp-server/kanti_mcp.py c/build/libkanti.dylib test/sentences.txt test/expected.txt
	python3 github-action/test/test_action.py c/build/libkanti.dylib test/sentences.txt test/expected.txt

clean:
	$(MAKE) -C c clean
	$(MAKE) -C cpp clean
	$(MAKE) -C lua clean
	$(MAKE) -C ruby clean
	$(MAKE) -C java clean
	$(MAKE) -C server clean
	$(MAKE) -C speech-dispatcher clean
