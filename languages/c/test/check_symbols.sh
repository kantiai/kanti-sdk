#!/bin/sh
# Verify that libkanti only exports public kanti_* symbols (internal kt_*/g2p_* symbols stay hidden).
set -eu

LIB="${1:-c/build/libkanti.1.0.2.dylib}"
if [ ! -f "$LIB" ]; then
    echo "error: library not found: $LIB" >&2
    exit 1
fi

exported="$(nm -gU "$LIB" 2>/dev/null | awk '$2 == "T" { sub(/^_/, "", $3); print $3 }' | sort)"
echo "Exported symbols in $LIB:"
echo "$exported"

# Confirm required public symbols exist
for sym in kanti_version kanti_abi_version kanti_sample_rate kanti_default_seed kanti_strerror kanti_init kanti_stream kanti_say kanti_wav kanti_wav_to_file kanti_free; do
    echo "$exported" | grep -qx "$sym" || {
        echo "FAIL: missing required symbol $sym" >&2
        exit 1
    }
done

# Confirm internal engine symbols do not leak
leaked="$(echo "$exported" | grep -v '^kanti_' || true)"
if [ -n "$leaked" ]; then
    echo "FAIL: leaked non-kanti symbols:" >&2
    echo "$leaked" >&2
    exit 1
fi

echo "ABI symbol visibility check passed (11 public symbols, 0 leaked)."
