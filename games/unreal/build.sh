#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
base=$PWD/unreal/Kanti/Source/ThirdParty
bash unreal/native.sh "$base"
python3 - <<'PY'
import json,pathlib
lines=open('test/sentences.txt').read().splitlines()
with open('unreal/Kanti/Source/Kanti/Private/KantiVectors.inl','w') as out:
 print('// Copyright 2026 Kanti AI. Apache-2.0.\nstatic const struct FKantiVector { const char* Text; int32 Count; uint32 Hash; } KantiVectors[] = {',file=out)
 for row in open('test/expected.txt'):
  i,n,h=map(int,row.split())
  print('    {%s, %d, %du},'%(json.dumps(lines[i-1],ensure_ascii=False),n,h),file=out)
 print('};',file=out)
PY
python3 unreal/archive.py
