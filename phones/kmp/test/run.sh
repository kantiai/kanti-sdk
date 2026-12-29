#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KMP_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
REPO_ROOT="$(cd "${KMP_DIR}/.." && pwd)"

: "${ANDROID_HOME:=${ANDROID_SDK_ROOT:-}}"
if [[ -z "${ANDROID_HOME}" || ! -d "${ANDROID_HOME}" ]]; then
  echo "error: set ANDROID_HOME (or ANDROID_SDK_ROOT) to your Android SDK directory" >&2
  exit 1
fi
if [[ -z "${JAVA_HOME:-}" ]]; then
  if command -v javac >/dev/null 2>&1; then
    JAVA_HOME="$(cd "$(dirname "$(command -v javac)")/.." && pwd)"
  else
    echo "error: JDK not found on PATH; install JDK 17+ or set JAVA_HOME" >&2
    exit 1
  fi
fi
: "${GRADLE_BIN:=gradle}"
if ! command -v "${GRADLE_BIN}" >/dev/null 2>&1 && [[ ! -x "${GRADLE_BIN}" ]]; then
  echo "error: gradle not found on PATH; install Gradle or set GRADLE_BIN" >&2
  exit 1
fi
if [[ -z "${KANTI_WORK_TMP:-}" ]]; then
  KANTI_WORK_TMP="$(mktemp -d "${TMPDIR:-/tmp}/kanti-phone-test.XXXXXX")"
  trap 'rm -rf "${KANTI_WORK_TMP}"' EXIT
fi

export ANDROID_HOME
export ANDROID_SDK_ROOT="${ANDROID_HOME}"
export JAVA_HOME
export PATH="${JAVA_HOME}/bin:${PATH}"
export GRADLE_USER_HOME="${GRADLE_USER_HOME:-${KANTI_WORK_TMP}/gradle-home}"
export KONAN_DATA_DIR="${KANTI_WORK_TMP}/konan"
export TMPDIR="${KANTI_WORK_TMP}"

mkdir -p "${KANTI_WORK_TMP}/kmp-host-jni" "${GRADLE_USER_HOME}" "${KONAN_DATA_DIR}"
HOST_LIB="${KANTI_WORK_TMP}/kmp-host-jni/libkanti_kmp_jni.dylib"

cc -O3 -std=c99 -ffp-contract=off -fno-fast-math -shared -fPIC \
  -I"${JAVA_HOME}/include" -I"${JAVA_HOME}/include/darwin" \
  -I"${KMP_DIR}/native/engine" '-DKT_WEIGHTS="kt_weights.h"' \
  "${KMP_DIR}/native/kanti_kmp_jni.c" \
  "${KMP_DIR}/native/engine/kt.c" \
  "${KMP_DIR}/native/engine/g2p.c" \
  -o "${HOST_LIB}" -lm -lpthread

cd "${KMP_DIR}"
"${GRADLE_BIN}" --no-daemon --max-workers=1 \
  :jvmTest \
  :assembleRelease \
  -Pkanti.hostOnly=true \
  -Dkanti.native.path="${HOST_LIB}" \
  -Dkanti.test.dir="${REPO_ROOT}/test"
