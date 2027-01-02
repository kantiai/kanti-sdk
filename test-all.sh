#!/usr/bin/env bash
# Run every Kanti Tiny SDK check that can execute on this Mac or Linux machine.
# Finds toolchains from PATH or documented environment variables, skips optional
# suites clearly when a toolchain is absent, and exits non-zero on any failure.
#
# Usage:
#   ./test-all.sh              Run all available checks and clean build outputs
#   ./test-all.sh --keep-build Keep temporary build outputs inside subtrees
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KEEP_BUILD=0
if [[ "${1:-}" == "--keep-build" ]]; then
  KEEP_BUILD=1
fi

SCRATCH="$(mktemp -d "${TMPDIR:-/tmp}/kanti-sdk-test.XXXXXX")"
export TMPDIR="$SCRATCH"
export KANTI_WORK_TMP="$SCRATCH"
export CARGO_TARGET_DIR="$SCRATCH/cargo-target"
export RAYON_NUM_THREADS=1

PASSED=()
SKIPPED=()
FAILED=()

cleanup() {
  if [[ "$KEEP_BUILD" -eq 0 ]]; then
    make -C "$REPO_ROOT/languages/c" clean >/dev/null 2>&1 || true
    make -C "$REPO_ROOT/languages/cpp" clean >/dev/null 2>&1 || true
    make -C "$REPO_ROOT/languages/lua" clean >/dev/null 2>&1 || true
    make -C "$REPO_ROOT/languages/ruby" clean >/dev/null 2>&1 || true
    make -C "$REPO_ROOT/languages/java" clean >/dev/null 2>&1 || true
    make -C "$REPO_ROOT/languages/server" clean >/dev/null 2>&1 || true
    make -C "$REPO_ROOT/languages/speech-dispatcher" clean >/dev/null 2>&1 || true
    rm -rf "$REPO_ROOT/languages/perl/Makefile" "$REPO_ROOT/languages/perl/Makefile.old" \
           "$REPO_ROOT/languages/perl/MYMETA."* "$REPO_ROOT/languages/perl/blib" \
           "$REPO_ROOT/languages/perl/pm_to_blib" \
           "$REPO_ROOT/languages/perl/TTS.c" "$REPO_ROOT/languages/perl/TTS.o" "$REPO_ROOT/languages/perl/TTS.bs" \
           "$REPO_ROOT/languages/perl/kanti.wav" 2>/dev/null || true
    rm -rf "$REPO_ROOT/addons/core/wasm/build" "$REPO_ROOT/addons/core/native/build" \
           "$REPO_ROOT/addons/openframeworks/build" \
           "$REPO_ROOT/addons/vscode/build" "$REPO_ROOT/addons/vscode/dist" \
           "$REPO_ROOT/addons/browser-extension/build" "$REPO_ROOT/addons/browser-extension/dist" \
           "$REPO_ROOT/addons/obsidian/dist" "$REPO_ROOT/addons/alfred/build" "$REPO_ROOT/addons/alfred/dist" \
           "$REPO_ROOT/addons/stream-deck/dist" "$REPO_ROOT/addons/libreoffice/dist" \
           "$REPO_ROOT/addons/libreoffice/ext/native" \
           "$REPO_ROOT/addons/google-workspace/dist" "$REPO_ROOT/addons/wordpress/build" "$REPO_ROOT/addons/wordpress/dist" \
           "$REPO_ROOT/addons/anki/dist" "$REPO_ROOT/addons/anki/addon/native" \
           "$REPO_ROOT/addons/calibre/dist" "$REPO_ROOT/addons/calibre/plugin/native" \
           "$REPO_ROOT/addons/blender/dist" "$REPO_ROOT/addons/jupyter/build" 2>/dev/null || true
    rm -rf "$REPO_ROOT/phones/swift/.build" 2>/dev/null || true
    rm -rf "$REPO_ROOT/games/native/build" "$REPO_ROOT/games/bevy/build" \
           "$REPO_ROOT/games/unreal/build" "$REPO_ROOT/games/baker/build" \
           "$REPO_ROOT/games/gmod/build" 2>/dev/null || true
    find "$REPO_ROOT" -name "__pycache__" -type d -prune -exec rm -rf {} + 2>/dev/null || true
  fi
  rm -rf "$SCRATCH"
}
trap cleanup EXIT

run_step() {
  local name="$1"
  shift
  echo "=== RUN: $name ==="
  if "$@"; then
    echo "PASS: $name"
    PASSED+=("$name")
  else
    echo "FAIL: $name" >&2
    FAILED+=("$name")
  fi
}

skip_step() {
  local name="$1"
  local reason="$2"
  echo "SKIP: $name ($reason)"
  SKIPPED+=("$name ($reason)")
}

have() {
  command -v "$1" >/dev/null 2>&1
}

have_cargo() {
  have cargo && cargo --version >/dev/null 2>&1
}

have_rustc() {
  have rustc && rustc --version >/dev/null 2>&1
}

cd "$REPO_ROOT"

# ---------------------------------------------------------------------------
# 0. Repository integrity
# ---------------------------------------------------------------------------
run_step "engine/sync --check" "$REPO_ROOT/engine/sync.sh" --check
if have python3; then
  run_step "languages/verify-repo" "$REPO_ROOT/languages/scripts/verify-repo.sh"
  run_step "languages/packaging-manifests" python3 "$REPO_ROOT/languages/packaging/test_manifests.py"
else
  skip_step "languages/packaging-manifests" "python3 missing"
fi

# ---------------------------------------------------------------------------
# 1. Web and Python (root)
# ---------------------------------------------------------------------------
if have node; then
  run_step "web/npm (50/50)" node "$REPO_ROOT/npm/test/proof.mjs"
  if [ -f "$REPO_ROOT/npm/build/relaxed.wasm" ]; then
    run_step "web/npm three builds (50/50 each)" node "$REPO_ROOT/npm/test/tiers.mjs"
  else
    skip_step "web/npm three builds" "run npm/build.sh first"
  fi
else
  skip_step "web/npm" "node missing"
fi

if have python3 && have cc; then
  run_step "python/wheel-and-proof (50/50)" bash -euo pipefail -c '
    cd "'"$REPO_ROOT"'"
    pydir="'"$SCRATCH"'/py-test"
    mkdir -p "$pydir/dist" "$pydir/site"
    PYTHONPATH=python python3 -c "import backend; backend.build_wheel(\"'"$SCRATCH"'/py-test/dist\")"
    python3 -m zipfile -e "$pydir"/dist/*.whl "$pydir/site"
    PYTHONPATH="$pydir/site" python3 -S python/test/proof.py
  '
else
  skip_step "python" "python3 or cc missing"
fi

# ---------------------------------------------------------------------------
# 2. Languages and Desktop (languages/)
# ---------------------------------------------------------------------------
LIB_EXT="so"
if [[ "$(uname -s)" == "Darwin" ]]; then
  LIB_EXT="dylib"
fi
LANG_LIB="$REPO_ROOT/languages/c/build/libkanti.${LIB_EXT}"

if have cc && have make; then
  run_step "languages/c (50/50 + ABI)" bash -euo pipefail -c '
    cd "'"$REPO_ROOT"'/languages"
    make -C c test
    if [[ "$(uname -s)" == "Darwin" ]]; then
      ./c/test/check_symbols.sh c/build/libkanti.1.1.0.dylib
    else
      ./c/test/check_symbols.sh c/build/libkanti.so.1.1.0
    fi
  '
  if have c++ || have g++ || have clang++; then
    run_step "languages/cpp (50/50)" make -C "$REPO_ROOT/languages/cpp" test
  else
    skip_step "languages/cpp" "C++ compiler missing"
  fi
  run_step "languages/server (50/50)" make -C "$REPO_ROOT/languages/server" test
  run_step "languages/speech-dispatcher (50/50)" make -C "$REPO_ROOT/languages/speech-dispatcher" test
else
  skip_step "languages/c,cpp,server,speech-dispatcher" "cc or make missing"
fi

if have_cargo; then
  run_step "languages/rust (50/50)" cargo test --offline -j1 --manifest-path "$REPO_ROOT/languages/rust/Cargo.toml" -- --test-threads=1
else
  skip_step "languages/rust" "cargo toolchain missing"
fi

if have go; then
  run_step "languages/go cgo+wazero (50/50)" bash -euo pipefail -c '
    cd "'"$REPO_ROOT"'/languages/go"
    CGO_ENABLED=1 go test -count=1 ./...
    CGO_ENABLED=0 go test -count=1 ./...
  '
else
  skip_step "languages/go" "go missing"
fi

if have dotnet && [[ -f "$LANG_LIB" ]]; then
  run_step "languages/dotnet (50/50)" bash -euo pipefail -c '
    cd "'"$REPO_ROOT"'/languages"
    KANTI_LIB="'"$LANG_LIB"'" dotnet run -c Release --project dotnet/Kanti.Tts.Tests -- test/sentences.txt test/expected.txt
  '
else
  skip_step "languages/dotnet" "dotnet missing"
fi

if have javac && have java && have make; then
  run_step "languages/java (50/50)" make -C "$REPO_ROOT/languages/java" test
else
  skip_step "languages/java" "javac/java missing"
fi

if have ruby && have make; then
  run_step "languages/ruby (50/50)" make -C "$REPO_ROOT/languages/ruby" test
else
  skip_step "languages/ruby" "ruby missing"
fi

if have php && php -m 2>/dev/null | grep -qi '^FFI$' && [[ -f "$LANG_LIB" ]]; then
  run_step "languages/php (50/50)" php -d ffi.enable=true "$REPO_ROOT/languages/php/test/test_kanti.php" "$LANG_LIB" "$REPO_ROOT/languages/test/sentences.txt" "$REPO_ROOT/languages/test/expected.txt"
else
  skip_step "languages/php" "php with FFI missing"
fi

if have lua && have make; then
  run_step "languages/lua (50/50)" make -C "$REPO_ROOT/languages/lua" test
else
  skip_step "languages/lua" "lua missing"
fi

if have zig; then
  run_step "languages/zig (50/50)" bash -euo pipefail -c 'cd "'"$REPO_ROOT"'/languages/zig" && zig build test'
else
  skip_step "languages/zig" "zig missing"
fi

if have elixir && have mix && have make; then
  run_step "languages/elixir (50/50)" make -C "$REPO_ROOT/languages/elixir" test
else
  skip_step "languages/elixir" "elixir/mix missing"
fi

if have julia && [[ -f "$LANG_LIB" ]]; then
  run_step "languages/julia (50/50)" julia "$REPO_ROOT/languages/julia/test/runtests.jl" "$LANG_LIB" "$REPO_ROOT/languages/test/sentences.txt" "$REPO_ROOT/languages/test/expected.txt"
else
  skip_step "languages/julia" "julia missing"
fi

if have perl && have make && [[ -f "$REPO_ROOT/languages/c/build/libkanti.a" ]]; then
  run_step "languages/perl (50/50)" bash -euo pipefail -c '
    cd "'"$REPO_ROOT"'/languages/perl"
    perl Makefile.PL >/dev/null
    make >/dev/null
    make test
  '
else
  skip_step "languages/perl" "perl or make missing"
fi

if have ocaml && have make; then
  run_step "languages/ocaml (50/50)" make -C "$REPO_ROOT/languages/ocaml" test
else
  skip_step "languages/ocaml" "ocaml missing"
fi

if have nim; then
  run_step "languages/nim (50/50)" nim c -r -d:release "--path:$REPO_ROOT/languages/nim/src" "$REPO_ROOT/languages/nim/test/test_kanti.nim" "$REPO_ROOT/languages/test/sentences.txt" "$REPO_ROOT/languages/test/expected.txt"
else
  skip_step "languages/nim" "nim missing"
fi

if have python3 && [[ -f "$LANG_LIB" ]]; then
  run_step "languages/home-assistant (50/50)" python3 "$REPO_ROOT/languages/home-assistant/test/test_wyoming.py" "$REPO_ROOT/languages/home-assistant/kanti_wyoming.py" "$LANG_LIB" "$REPO_ROOT/languages/test/sentences.txt" "$REPO_ROOT/languages/test/expected.txt"
  run_step "languages/nvda (50/50)" python3 "$REPO_ROOT/languages/nvda/test/test_nvda.py" "$LANG_LIB" "$REPO_ROOT/languages/test/sentences.txt" "$REPO_ROOT/languages/test/expected.txt"
  run_step "languages/mcp-server (50/50)" python3 "$REPO_ROOT/languages/mcp-server/test/test_mcp.py" "$REPO_ROOT/languages/mcp-server/kanti_mcp.py" "$LANG_LIB" "$REPO_ROOT/languages/test/sentences.txt" "$REPO_ROOT/languages/test/expected.txt"
  run_step "languages/github-action (50/50)" python3 "$REPO_ROOT/languages/github-action/test/test_action.py" "$LANG_LIB" "$REPO_ROOT/languages/test/sentences.txt" "$REPO_ROOT/languages/test/expected.txt"
else
  skip_step "languages/systems" "python3 or libkanti missing"
fi

# ---------------------------------------------------------------------------
# 3. Editors, Creative Tools, and Apps (addons/)
# ---------------------------------------------------------------------------
mkdir -p "$REPO_ROOT/addons/core/wasm/build"
cp "$REPO_ROOT/addons/vscode/wasm/kanti.wasm" "$REPO_ROOT/addons/core/wasm/build/kanti.wasm"
cp "$REPO_ROOT/addons/vscode/wasm/kanti-simd.wasm" "$REPO_ROOT/addons/core/wasm/build/kanti-simd.wasm"

if have node; then
  run_step "addons/core/wasm (50/50)" node "$REPO_ROOT/addons/core/wasm/test/proof.mjs"
else
  skip_step "addons/core/wasm" "node missing"
fi

if have cc && have make; then
  run_step "addons/core/native (50/50)" make -C "$REPO_ROOT/addons/core/native" test
else
  skip_step "addons/core/native" "cc or make missing"
fi

if have node; then
  for a in vscode browser-extension obsidian raycast stream-deck node-red google-workspace wordpress max-for-live; do
    run_step "addons/$a (50/50)" bash -euo pipefail -c '
      cd "'"$REPO_ROOT"'/addons"
      if [[ -f "'"$a"'/build.js" ]]; then node "'"$a"'/build.js" >/dev/null; fi
      node "'"$a"'/test/proof.js"
    '
  done
  for a in coding-assistants p5js; do
    run_step "addons/$a (50/50)" bash -euo pipefail -c 'cd "'"$REPO_ROOT"'/addons" && node "'"$a"'/test/proof.mjs"'
  done
fi

if have python3 && [[ -x "$REPO_ROOT/addons/core/native/build/kanti-tts" ]]; then
  for a in sublime jupyter davinci-resolve audacity touchdesigner autohotkey libreoffice anki calibre; do
    run_step "addons/$a (50/50)" bash -euo pipefail -c '
      cd "'"$REPO_ROOT"'/addons"
      if [[ -x "'"$a"'/build.sh" ]] && [[ "'"$a"'" != "jupyter" ]]; then "./'"$a"'/build.sh" >/dev/null; fi
      python3 "'"$a"'/test/proof.py"
    '
  done
fi

if have lua && [[ -x "$REPO_ROOT/addons/core/native/build/kanti-tts" ]]; then
  for a in neovim reaper obs; do
    run_step "addons/$a (50/50)" bash -euo pipefail -c 'cd "'"$REPO_ROOT"'/addons" && lua "'"$a"'/test/proof.lua"'
  done
else
  skip_step "addons/neovim,reaper,obs" "lua missing"
fi

if [[ -x "$REPO_ROOT/addons/core/native/build/kanti-tts" ]]; then
  for a in shell zed xcode alfred apple-shortcuts; do
    run_step "addons/$a (50/50)" bash -euo pipefail -c '
      cd "'"$REPO_ROOT"'/addons"
      if [[ -x "'"$a"'/build.sh" ]]; then "./'"$a"'/build.sh" >/dev/null; fi
      "./'"$a"'/test/proof.sh"
    '
  done
  if have emacs; then
    run_step "addons/emacs (50/50)" bash -euo pipefail -c 'cd "'"$REPO_ROOT"'/addons" && ./emacs/test/proof.sh'
  else
    skip_step "addons/emacs" "emacs missing"
  fi
  if have c++ || have g++ || have clang++; then
    run_step "addons/openframeworks (50/50)" make -C "$REPO_ROOT/addons/openframeworks" test
  fi
  if have blender; then
    run_step "addons/blender (50/50 + VSE/lip-sync)" bash -euo pipefail -c 'cd "'"$REPO_ROOT"'/addons" && blender --background --factory-startup --python-exit-code 1 --python blender/test/proof_blender.py'
  else
    skip_step "addons/blender" "blender missing"
  fi
fi

# ---------------------------------------------------------------------------
# 4. Phones (phones/)
# ---------------------------------------------------------------------------
if have swift; then
  SWIFT_FLAGS=(-c release --package-path "$REPO_ROOT/phones/swift")
  if [[ "$(uname -s)" == "Darwin" ]]; then
    SWIFT_FLAGS=(--disable-sandbox "${SWIFT_FLAGS[@]}")
  fi
  run_step "phones/swift (50/50)" swift test "${SWIFT_FLAGS[@]}"
else
  skip_step "phones/swift" "swift missing"
fi

if have node && have cc; then
  run_step "phones/react-native (50/50)" "$REPO_ROOT/phones/react-native/test/run.sh"
  run_step "phones/capacitor (50/50)" "$REPO_ROOT/phones/capacitor/test/run.sh"
else
  skip_step "phones/react-native,capacitor" "node or cc missing"
fi

if have dart && have cc; then
  run_step "phones/flutter (50/50)" "$REPO_ROOT/phones/flutter/test/run.sh"
else
  skip_step "phones/flutter" "dart missing"
fi

if [[ -n "${ANDROID_HOME:-}" ]] && have gradle; then
  run_step "phones/android (50/50)" "$REPO_ROOT/phones/android/test/run.sh"
  run_step "phones/kmp (50/50)" "$REPO_ROOT/phones/kmp/test/run.sh"
else
  skip_step "phones/android,kmp" "ANDROID_HOME or gradle not configured"
fi

# ---------------------------------------------------------------------------
# 5. Game Engines (games/)
# ---------------------------------------------------------------------------
if have cc && have python3 && have node; then
  run_step "games/native-objects" bash -euo pipefail -c 'cd "'"$REPO_ROOT"'/games" && sh native/objects.sh'
  if [[ "$(uname -s)" == "Darwin" ]]; then
    run_step "games/unreal-mac (50/50)" bash -euo pipefail -c 'cd "'"$REPO_ROOT"'/games" && sh unreal/test/native.sh'
  fi
  if have_rustc; then
    run_step "games/bevy (50/50)" bash -euo pipefail -c 'cd "'"$REPO_ROOT"'/games" && sh bevy/test/run.sh'
  else
    skip_step "games/bevy" "rustc toolchain missing"
  fi
  run_step "games/baker (50/50)" bash -euo pipefail -c '
    cd "'"$REPO_ROOT"'/games"
    python3 baker/build.py
    node baker/test/proof.cjs
    ./baker/kanti-lines baker/example/script.csv baker/build
    python3 uefn/test/check.py
  '
  if have lua; then
    run_step "games/gmod" bash -euo pipefail -c 'cd "'"$REPO_ROOT"'/games" && sh gmod/test/run.sh'
  fi
else
  skip_step "games/core" "cc, python3, or node missing"
fi

if [[ -n "${GODOT:-}" ]] && [[ -x "${GODOT}" ]]; then
  run_step "games/godot (50/50)" bash -euo pipefail -c 'cd "'"$REPO_ROOT"'/games" && bash godot/test/package.sh'
else
  skip_step "games/godot" "GODOT env var not set"
fi

# ---------------------------------------------------------------------------
# 6. Boards and Embedded (boards/)
# ---------------------------------------------------------------------------
if have cc && (have c++ || have g++ || have clang++); then
  run_step "boards/c-profiles (50/50 flash+compact+psram)" "$REPO_ROOT/boards/test/run.sh"
  run_step "boards/esp-idf two cores (50/50)" "$REPO_ROOT/boards/test/idf/run.sh"
  run_step "boards/arduino-guards (8/8)" "$REPO_ROOT/boards/arduino/test/guards.sh"
else
  skip_step "boards/c-profiles" "cc or c++ missing"
fi

if have_cargo; then
  run_step "boards/rust-embedded (50/50 default+compact)" "$REPO_ROOT/boards/rust/test/check.sh"
else
  skip_step "boards/rust-embedded" "cargo toolchain missing"
fi

if have python3; then
  run_step "boards/circuitpython" python3 "$REPO_ROOT/boards/circuitpython/test/check.py"
fi

if have arduino-lint; then
  run_step "boards/arduino-lint" arduino-lint --compliance strict --library-manager submit "$REPO_ROOT/boards/arduino/KantiTTS"
else
  skip_step "boards/arduino-lint" "arduino-lint missing"
fi

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
echo ""
echo "============================================================"
echo "Kanti SDK test-all summary"
echo "  PASSED : ${#PASSED[@]}"
echo "  SKIPPED: ${#SKIPPED[@]}"
echo "  FAILED : ${#FAILED[@]}"
echo "============================================================"
if [[ "${#SKIPPED[@]}" -gt 0 ]]; then
  echo "Skipped (optional toolchains not on PATH):"
  for s in "${SKIPPED[@]}"; do
    echo "  - $s"
  done
fi
if [[ "${#FAILED[@]}" -gt 0 ]]; then
  echo "FAILED:" >&2
  for f in "${FAILED[@]}"; do
    echo "  - $f" >&2
  done
  exit 1
fi
