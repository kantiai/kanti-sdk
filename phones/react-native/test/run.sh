#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RN_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
if [[ -z "${KANTI_WORK_TMP:-}" ]]; then
  KANTI_WORK_TMP="$(mktemp -d "${TMPDIR:-/tmp}/kanti-phone-test.XXXXXX")"
  trap 'rm -rf "${KANTI_WORK_TMP}"' EXIT
fi

NODE_INC="$(node -e 'const fs=require("fs"),p=require("path");const a=p.resolve(p.dirname(fs.realpathSync(process.execPath)),"..","include","node");const b=p.join(process.config.variables.node_prefix||"","include","node");console.log(fs.existsSync(p.join(a,"node_api.h"))?a:b);')"
OUT_DIR="${KANTI_WORK_TMP}/rn-host"
mkdir -p "${OUT_DIR}"

# Compile unchanged C99 engine + C++ core + Node N-API host test bridge
cc -O3 -std=c99 -ffp-contract=off -fno-fast-math -fPIC -c \
  -I"${RN_DIR}/cpp/engine" '-DKT_WEIGHTS="kt_weights.h"' \
  "${RN_DIR}/cpp/engine/kt.c" -o "${OUT_DIR}/kt.o"
cc -O3 -std=c99 -ffp-contract=off -fno-fast-math -fPIC -c \
  -I"${RN_DIR}/cpp/engine" '-DKT_WEIGHTS="kt_weights.h"' \
  "${RN_DIR}/cpp/engine/g2p.c" -o "${OUT_DIR}/g2p.o"
c++ -O3 -std=c++17 -ffp-contract=off -fno-fast-math -fPIC -shared -undefined dynamic_lookup \
  -I"${NODE_INC}" -I"${RN_DIR}/cpp" -I"${RN_DIR}/cpp/engine" \
  "${RN_DIR}/cpp/KantiTtsCore.cpp" \
  "${RN_DIR}/test/kanti_node_bridge.cpp" \
  "${OUT_DIR}/kt.o" "${OUT_DIR}/g2p.o" \
  -o "${OUT_DIR}/kanti_rn_host.node" -lm

KANTI_RN_ADDON="${OUT_DIR}/kanti_rn_host.node" node "${RN_DIR}/test/run_tests.ts"
