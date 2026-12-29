#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FLUTTER_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
if [[ -z "${KANTI_WORK_TMP:-}" ]]; then
  KANTI_WORK_TMP="$(mktemp -d "${TMPDIR:-/tmp}/kanti-phone-test.XXXXXX")"
  trap 'rm -rf "${KANTI_WORK_TMP}"' EXIT
fi
: "${DART_BIN:=dart}"
if ! command -v "${DART_BIN}" >/dev/null 2>&1; then
  echo "error: dart not found on PATH; install Dart or set DART_BIN" >&2
  exit 1
fi

OUT_DIR="${KANTI_WORK_TMP}/flutter-host"
mkdir -p "${OUT_DIR}"

LIB_EXT="so"
if [[ "$(uname -s)" == "Darwin" ]]; then
  LIB_EXT="dylib"
fi
HOST_LIB="${OUT_DIR}/libkanti_tts_ffi.${LIB_EXT}"

cc -O3 -std=c99 -ffp-contract=off -fno-fast-math -shared -fPIC \
  -I"${FLUTTER_DIR}/src" -I"${FLUTTER_DIR}/src/engine" \
  '-DKT_WEIGHTS="kt_weights.h"' \
  "${FLUTTER_DIR}/src/kanti_flutter_ffi.c" \
  "${FLUTTER_DIR}/src/engine/kt.c" \
  "${FLUTTER_DIR}/src/engine/g2p.c" \
  -o "${HOST_LIB}" -lm -lpthread

KANTI_FLUTTER_LIB="${HOST_LIB}" "${DART_BIN}" run "${FLUTTER_DIR}/test/kanti_tts_test.dart"
