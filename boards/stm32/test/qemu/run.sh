#!/bin/bash
# Speaks 50 sentences on an emulated Cortex-M7. Set CC and LD for another toolchain.
set -euo pipefail
cd "$(dirname "$0")/../.."
src=src; [ -e src/voice.c ] || src=../arduino/KantiTTS/src
text=test; [ -e test/sentences.txt ] || text=../test
bin="${LLVM_BIN:-/opt/homebrew/opt/llvm/bin}"
CC="${CC:-$bin/clang --target=arm-none-eabi}"
LD="${LD:-/opt/homebrew/opt/lld/bin/ld.lld}"
d=$(mktemp -d "${TMPDIR:-/tmp}/kanti-m7.XXXXXX")
trap 'rm -rf "$d"' EXIT
python3 - "$text" > "$d/sentences.h" <<'P'
import json, sys
text = open(sys.argv[1] + "/sentences.txt").read().splitlines()
want = [r.split() for r in open(sys.argv[1] + "/expected.txt")]
print("static const char *const sentences[50] = {" + ",\n".join(json.dumps(t) for t in text) + "};")
print("static const struct { uint32_t samples, hash; } expected[50] = {" + ",".join("{%su,%su}" % (r[1], r[2]) for r in want) + "};")
P
flags=(-mcpu=cortex-m7 -mthumb -mfloat-abi=hard -mfpu=fpv5-d16 -std=gnu99 -O2 -ffreestanding -fno-fast-math -ffp-contract=off
  -fwrapv -fno-strict-aliasing -fno-unwind-tables -I"$src" -I"$d" '-DKT_WEIGHTS="kt_weights.h"')
# The bare compiler has no C library, so these are the declarations the voice uses. main.c defines them.
cat > "$d/string.h" <<'H'
/* Declarations for cross-compiling objects. Firmware provides libc. */
#include <stddef.h>
void *memchr(const void *,int,size_t);
void *memcpy(void *,const void *,size_t);
void *memmove(void *,const void *,size_t);
void *memset(void *,int,size_t);
int memcmp(const void *,const void *,size_t);
int strcmp(const char *,const char *);
int strncmp(const char *,const char *,size_t);
size_t strlen(const char *);
char *strchr(const char *,int);
char *strstr(const char *,const char *);
H
for f in voice.c kanti.c engine/g2p.c; do $CC "${flags[@]}" -c "$src/$f" -o "$d/$(basename "$f").o"; done
for part in 0 1 2; do
  $CC "${flags[@]}" -fno-builtin -DPART=$part -DPARTS=3 -c test/qemu/main.c -o "$d/main$part.obj"
  $LD -T test/qemu/mps2.ld "$d/main$part.obj" "$d"/*.o -o "$d/$part.elf"
  timeout 300 qemu-system-arm -machine mps2-an500 -semihosting -nographic -monitor none -serial null -kernel "$d/$part.elf" > "$d/$part.txt" 2>&1 &
done
wait
"$bin/llvm-size" "$d/0.elf" 2>/dev/null || true
cat "$d"/?.txt
[ "$(cat "$d"/?.txt | awk '/ sentences match/ && $1 == $3 {n += $1} END {print n}')" = 50 ]
echo "50 of 50 sentences match on a Cortex-M7, sample for sample"
