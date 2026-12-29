#!/usr/bin/env bash
# Verify engine SHA256SUMS across all mirrors and licences.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${REPO_ROOT}"
./engine/sync.sh --check
