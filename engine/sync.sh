#!/bin/sh
# Unified Kanti Tiny engine sync and checksum verifier for kanti-sdk.
#
# Usage:
#   ./engine/sync.sh /path/to/kanti-tts    Sync from a verified kanti-tts checkout and update all mirrors
#   ./engine/sync.sh --check               Verify canonical engine files and every mirror offline
set -eu

REPO_ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$REPO_ROOT"

hash_file() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  else
    shasum -a 256 "$1" | awk '{print $1}'
  fi
}

check_sums_file() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum -c "$1" >/dev/null
  else
    shasum -a 256 -c "$1" >/dev/null
  fi
}

# Core C99 engine files present in every standard mirror
CORE_ENGINE_FILES="
engine/g2p.c
engine/g2p.h
engine/g2p_ctx.h
engine/g2p_ctx_data.h
engine/g2p_norm.h
engine/g2p_words.h
engine/g2p_words_data.h
engine/kt.c
engine/kt.h
engine/kt_fast.inc
engine/kt_math.inc
engine/kt_simd.inc
engine/kt_tables.c
engine/kt_weights.h
"

# Mirrors that hold the 14 core C99 engine files (or 13 without kt_tables.c for phone packages)
SUBTREE_ENGINES="
languages/engine
addons/engine
phones/engine
games/engine
"

PHONE_MIRRORS="
phones/swift/Sources/CKanti/engine
phones/android/kanti-tts/src/main/cpp/engine
phones/react-native/cpp/engine
phones/flutter/src/engine
phones/capacitor/ios/Sources/CKantiCap/engine
phones/kmp/native/engine
"

# Phone packages that split long texts with phones/common/kt_long.h
LONG_TEXT="
phones/swift/Sources/CKanti/engine
phones/android/kanti-tts/src/main/cpp/engine
phones/react-native/cpp/engine
phones/capacitor/ios/Sources/CKantiCap/engine
"

GO_HEADERS="g2p.h g2p_ctx.h g2p_ctx_data.h g2p_norm.h g2p_words.h g2p_words_data.h kt.h kt_fast.inc kt_math.inc kt_simd.inc kt_weights.h"

UNITY_IOS="games/unity/Assets/KantiTiny/Runtime/Plugins/iOS"
UNITY_FILES="kt.c g2p.c $GO_HEADERS"
unity_copy() {
  case "$1" in
    *.c) printf '%s\n' '#if __FAST_MATH__' '#error Disable fast math for Kanti' '#endif' '#pragma clang fp contract(off)' '#define KT_WEIGHTS "kt_weights.h"' ;;
  esac
  cat "engine/$1"
}

LEGAL_FILES="LICENSE NOTICE CMUDICT-LICENSE"
TEST_FILES="test/sentences.txt test/expected.txt"

CHECK_ONLY=0
SRC=""
if [ "${1:-}" = "--check" ]; then
  CHECK_ONLY=1
elif [ -n "${1:-}" ]; then
  SRC="$1"
else
  echo "usage: engine/sync.sh /path/to/kanti-tts | engine/sync.sh --check" >&2
  exit 2
fi

if [ "$CHECK_ONLY" -eq 0 ]; then
  if [ ! -f "$SRC/SHA256SUMS" ]; then
    echo "error: SHA256SUMS not found in $SRC" >&2
    exit 1
  fi
  echo "Verifying upstream kanti-tts checkout at $SRC..."
  (cd "$SRC" && check_sums_file SHA256SUMS)

  # 1. Refresh canonical root copies (preserving exact SHA256SUMS format expected by python/backend.py)
  mkdir -p engine test
  grep -E '  (engine/|test/[a-z]+[.]txt$|LICENSE$|NOTICE$|CMUDICT-LICENSE$)' "$SRC/SHA256SUMS" > SHA256SUMS
  while read -r _sum file; do
    cp "$SRC/$file" "$file"
  done < SHA256SUMS
  check_sums_file SHA256SUMS
  # Files that upstream no longer has
  for dir in engine $SUBTREE_ENGINES $PHONE_MIRRORS; do
    for f in "$dir"/*.inc; do [ -f "$SRC/engine/$(basename "$f")" ] || [ ! -f "$f" ] || rm "$f"; done
  done

  # 2. Propagate to subtree engine/, test/, legal, and SHA256SUMS
  for dir in $SUBTREE_ENGINES; do
    sub="${dir%/engine}"
    mkdir -p "$dir" "$sub/test"
    for f in $CORE_ENGINE_FILES; do
      cp "$f" "$dir/$(basename "$f")"
    done
    for f in $TEST_FILES; do
      cp "$f" "$sub/$f"
    done
    for f in $LEGAL_FILES; do
      cp "$f" "$sub/$f"
    done
    # A subtree with its own list carries every file on it
    if [ -f "$sub/SHA256SUMS" ]; then
      cp SHA256SUMS "$sub/SHA256SUMS"
      while read -r _sum f; do cp "$f" "$sub/$f"; done < SHA256SUMS
    fi
    if [ -f "$dir/SHA256SUMS.upstream" ]; then
      cp "$SRC/SHA256SUMS" "$dir/SHA256SUMS.upstream"
    fi
  done

  # 3. Propagate phone self-contained package engine mirrors and licences
  for dir in $PHONE_MIRRORS; do
    mkdir -p "$dir"
    for f in $CORE_ENGINE_FILES; do
      base="$(basename "$f")"
      [ "$base" = "kt_tables.c" ] && continue
      cp "$f" "$dir/$base"
    done
  done
  for dir in $LONG_TEXT; do cp phones/common/kt_long.h "$dir/kt_long.h"; done
  for pkg in swift android react-native flutter capacitor kmp; do
    for f in $LEGAL_FILES; do
      cp "$f" "phones/$pkg/$f"
    done
  done

  # 4. Propagate languages/ per-package licences
  for pkg in c cpp rust/kanti-tts-sys rust/kanti-tts go dotnet java ruby php lua zig elixir julia perl ocaml nim server docker home-assistant speech-dispatcher nvda mcp-server github-action; do
    if [ -d "languages/$pkg" ]; then
      for f in $LEGAL_FILES; do
        cp "$f" "languages/$pkg/$f"
      done
    fi
  done

  # The Go module holds only its own folder, so it carries the C sources as well
  for f in $GO_HEADERS; do cp "engine/$f" "languages/go/$f"; done
  cp engine/kt.c languages/go/kt.c.inc
  cp engine/g2p.c languages/go/g2p.c.inc
  cp languages/c/src/kanti_lib.c languages/go/kanti_lib.c.inc
  cp languages/c/include/kanti.h languages/go/kanti.h

  # 5. Refresh boards/ embedded engine (flash tables + ESP32-C3 compact voice)
  work="$(mktemp -d "${TMPDIR:-/tmp}/kanti-boards-sync.XXXXXX")"
  trap 'rm -rf "$work"' EXIT
  while read -r _sha file; do
    mkdir -p "$work/$(dirname "$file")"
    cp "$SRC/$file" "$work/$file"
  done < boards/engine/SHA256SUMS
  (cd "$work" && check_sums_file "$REPO_ROOT/boards/engine/SHA256SUMS")
  "${CC:-cc}" -std=c99 -O2 -fno-fast-math -ffp-contract=off '-DKT_WEIGHTS="kt_weights.h"' \
    "$work/engine/kt_tables.c" "$work/engine/g2p.c" -o "$work/tables"
  "$work/tables" > "$work/engine/kt_tables.h"

  bdst="boards/arduino/KantiTTS/src/engine"
  mkdir -p "$bdst" boards/test
  for f in $LEGAL_FILES; do
    for pkg in boards boards/arduino/KantiTTS boards/rust/kanti-tts-embedded boards/rust/kanti-tts-embedded-sys; do
      cp "$work/$f" "$pkg/$f"
    done
  done
  cp "$work"/test/*.txt boards/test/
  cp "$work"/engine/*.h "$work"/engine/*.inc "$bdst/"
  # engine/g2p.c there is a small wrapper that picks the chip text rules
  for f in kt.c g2p.c kt_dual_freertos.c; do cp "$work/engine/$f" "$bdst/$f.inc"; done
  c3="$work/firmware/esp32-c3/voice"
  cp "$c3"/kt_*.h "$c3"/kt_clz8.inc "$bdst/"
  cp "$c3/kt_c3.c" "$bdst/kt_c3.c.inc"
  cp "$c3/kt_rv32.S" "$bdst/kt_rv32.S.inc"

  # Unity hands its iOS plug-in folder to Xcode, which takes no compiler flags per file
  for f in $UNITY_FILES; do unity_copy "$f" > "$UNITY_IOS/$f"; done

  # 6. Refresh games/web/npm mirror from root npm/
  sh games/web/sync.sh "$REPO_ROOT/npm"
fi

# Verify canonical root SHA256SUMS
check_sums_file SHA256SUMS

verify_pair() {
  canon="$1"
  copy="$2"
  if [ ! -f "$copy" ]; then
    echo "error: missing mirror file $copy" >&2
    exit 1
  fi
  h1="$(hash_file "$canon")"
  h2="$(hash_file "$copy")"
  if [ "$h1" != "$h2" ]; then
    echo "error: checksum mismatch between $canon and $copy" >&2
    exit 1
  fi
}

# Verify subtree engine mirrors, tests, and legal files
for dir in $SUBTREE_ENGINES; do
  sub="${dir%/engine}"
  for f in $CORE_ENGINE_FILES; do
    base="$(basename "$f")"
    if [ -f "$dir/$base" ]; then
      verify_pair "$f" "$dir/$base"
    fi
  done
  for f in $TEST_FILES $LEGAL_FILES; do
    verify_pair "$f" "$sub/$f"
  done
  if [ -f "$sub/SHA256SUMS" ]; then
    verify_pair SHA256SUMS "$sub/SHA256SUMS"
    (cd "$sub" && check_sums_file SHA256SUMS)
  fi
done

# Verify phone self-contained engine mirrors
for dir in $PHONE_MIRRORS; do
  for f in $CORE_ENGINE_FILES; do
    base="$(basename "$f")"
    [ "$base" = "kt_tables.c" ] && continue
    verify_pair "$f" "$dir/$base"
  done
done

for dir in $LONG_TEXT; do verify_pair phones/common/kt_long.h "$dir/kt_long.h"; done

# Verify the Go module copies
for f in $GO_HEADERS; do verify_pair "engine/$f" "languages/go/$f"; done
verify_pair engine/kt.c languages/go/kt.c.inc
verify_pair engine/g2p.c languages/go/g2p.c.inc
verify_pair languages/c/src/kanti_lib.c languages/go/kanti_lib.c.inc
verify_pair languages/c/include/kanti.h languages/go/kanti.h

# Verify boards embedded engine files match canonical root engine
bdst="boards/arduino/KantiTTS/src/engine"
for f in g2p.h g2p_ctx.h g2p_ctx_data.h g2p_norm.h g2p_words.h g2p_words_data.h kt.h kt_fast.inc kt_math.inc kt_simd.inc kt_weights.h kt_arm_dsp.inc kt_p4.inc kt_psram.inc kt_rv32.inc; do
  verify_pair "engine/$f" "$bdst/$f"
done
for f in kt.c g2p.c kt_dual_freertos.c; do verify_pair "engine/$f" "$bdst/$f.inc"; done
for f in $UNITY_FILES; do
  unity_copy "$f" | cmp -s - "$UNITY_IOS/$f" || { echo "error: $UNITY_IOS/$f differs from engine/$f" >&2; exit 1; }
done
for f in $TEST_FILES $LEGAL_FILES; do
  verify_pair "$f" "boards/$f"
done

# Verify games/web/npm matches root npm/
(cd games/web && check_sums_file SHA256SUMS)
for f in index.js node.js play.js runtime.js element.js element.d.ts core.js cli.js voice.js index.d.ts browser.d.ts package.json LICENSE NOTICE CMUDICT-LICENSE; do
  verify_pair "npm/$f" "games/web/npm/$f"
done

echo "engine/sync.sh: OK (canonical SHA256SUMS and all engine, board, phone, and web mirrors verified)"
