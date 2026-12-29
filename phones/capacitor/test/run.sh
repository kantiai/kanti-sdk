#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CAP_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
if [[ -z "${KANTI_WORK_TMP:-}" ]]; then
  KANTI_WORK_TMP="$(mktemp -d "${TMPDIR:-/tmp}/kanti-phone-test.XXXXXX")"
  trap 'rm -rf "${KANTI_WORK_TMP}"' EXIT
fi

NODE_INC="$(node -e 'const fs=require("fs"),p=require("path");const a=p.resolve(p.dirname(fs.realpathSync(process.execPath)),"..","include","node");const b=p.join(process.config.variables.node_prefix||"","include","node");console.log(fs.existsSync(p.join(a,"node_api.h"))?a:b);')"
OUT_DIR="${KANTI_WORK_TMP}/capacitor-host"
mkdir -p "${OUT_DIR}"

cc -O3 -std=c99 -ffp-contract=off -fno-fast-math -fPIC -shared -undefined dynamic_lookup \
  -I"${NODE_INC}" -I"${CAP_DIR}/ios/Sources/CKantiCap/engine" \
  '-DKT_WEIGHTS="kt_weights.h"' \
  "${CAP_DIR}/test/kanti_cap_node.c" \
  "${CAP_DIR}/ios/Sources/CKantiCap/engine/kt.c" \
  "${CAP_DIR}/ios/Sources/CKantiCap/engine/g2p.c" \
  -o "${OUT_DIR}/kanti_cap_host.node" -lm -lpthread

KANTI_CAP_ADDON="${OUT_DIR}/kanti_cap_host.node" node "${CAP_DIR}/test/run_tests.ts"
