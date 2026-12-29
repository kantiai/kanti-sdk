#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
cargo test --offline -j1 -- --test-threads=1
cargo test --offline -j1 --features compact -- --test-threads=1
