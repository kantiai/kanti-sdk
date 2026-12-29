#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ANDROID_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
REPO_ROOT="$(cd "${ANDROID_DIR}/.." && pwd)"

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
export TMPDIR="${KANTI_WORK_TMP}"

mkdir -p "${KANTI_WORK_TMP}/host-jni" "${GRADLE_USER_HOME}"

# 1. Build host JNI shared library from the exact same CMake sources (unchanged engine)
HOST_LIB="${KANTI_WORK_TMP}/host-jni/libkanti_tts.dylib"
cc -O3 -std=c99 -ffp-contract=off -fno-fast-math -shared -fPIC \
  -I"${JAVA_HOME}/include" -I"${JAVA_HOME}/include/darwin" \
  -I"${ANDROID_DIR}/kanti-tts/src/main/cpp/engine" \
  '-DKT_WEIGHTS="kt_weights.h"' \
  "${ANDROID_DIR}/kanti-tts/src/main/cpp/kanti_jni.c" \
  "${ANDROID_DIR}/kanti-tts/src/main/cpp/engine/kt.c" \
  "${ANDROID_DIR}/kanti-tts/src/main/cpp/engine/g2p.c" \
  -o "${HOST_LIB}" -lm -lpthread

# 2. Build release AAR (arm64-v8a, armeabi-v7a, x86_64) + run host JVM unit tests (50 sentences)
cd "${ANDROID_DIR}"
"${GRADLE_BIN}" --no-daemon --max-workers=1 \
  :kanti-tts:assembleRelease \
  :kanti-tts:testReleaseUnitTest \
  -Dkanti.native.path="${HOST_LIB}" \
  -Dkanti.test.dir="${REPO_ROOT}/test"

# 3. Verify 16 KB ELF LOAD alignment on every .so inside the built AAR
AAR="${ANDROID_DIR}/kanti-tts/build/outputs/aar/kanti-tts-release.aar"
READELF="${ANDROID_HOME}/ndk/27.1.12297006/toolchains/llvm/prebuilt/darwin-x86_64/bin/llvm-readelf"
UNPACK="${KANTI_WORK_TMP}/aar-check"
rm -rf "${UNPACK}"
mkdir -p "${UNPACK}"
unzip -q "${AAR}" -d "${UNPACK}"

for abi in arm64-v8a armeabi-v7a x86_64; do
  SO="${UNPACK}/jni/${abi}/libkanti_tts.so"
  if [[ ! -f "${SO}" ]]; then
    echo "ERROR: Missing ${abi} library in AAR" >&2
    exit 1
  fi
  echo "=== ELF LOAD alignment check: ${abi} ==="
  "${READELF}" -l "${SO}" | grep "LOAD"
  if "${READELF}" -l "${SO}" | awk '/LOAD/ { if ($NF != "0x4000") exit 1 }'; then
    echo "OK: ${abi} is 16 KB (0x4000) page aligned"
  else
    echo "ERROR: ${abi} is NOT 16 KB aligned" >&2
    exit 1
  fi
done

JAR_LIST="$(unzip -l "${UNPACK}/classes.jar")"
for meta in LICENSE NOTICE CMUDICT-LICENSE cmake/CMakeLists.txt cmake/kanti_jni.c cmake/engine/kt.c; do
  if ! printf '%s\n' "${JAR_LIST}" | grep -q "META-INF/kanti-tts/${meta}"; then
    echo "ERROR: Missing META-INF/kanti-tts/${meta} in AAR classes.jar" >&2
    exit 1
  fi
done
rm -rf "${UNPACK}"
echo "Android AAR + 16 KB alignment + 50-sentence JNI Flow tests OK."
