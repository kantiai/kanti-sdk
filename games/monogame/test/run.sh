#!/bin/bash
set -eu
m=${MONO_ROOT:?Set MONO_ROOT to your Mono installation root (bin/mono and lib/mono/4.5/csc.exe)}
mkdir -p monogame/build
"$m/bin/mono" "$m/lib/mono/4.5/csc.exe" -nologo -langversion:latest -out:monogame/build/proof.exe monogame/*.cs unity/test/MonoProof.cs
echo '<configuration><dllmap dll="kanti" target="'"$PWD"'/native/bin/libkanti.dylib"/></configuration>' >monogame/build/proof.exe.config
"$m/bin/mono" monogame/build/proof.exe
