#!/bin/bash
set -eu
s=${SCRIPTING:?Set SCRIPTING to the Unity Scripting directory containing NetCoreRuntime and DotNetSdkRoslyn}
out=$PWD/monogame/build/net8
mkdir -p "$out"
export DOTNET_CLI_HOME="$out" DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
cp "$MG"/{MonoGame.Framework,NVorbis}.dll "$out/"
cp "$MG"/runtimes/osx/native/*.dylib "$out/"
cp native/bin/libkanti.dylib "$out/"
printf '%s\n' '{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App","version":"8.0.0"}}}' > "$out/Host.runtimeconfig.json"
refs=()
for dll in "$NET8"/shared/Microsoft.NETCore.App/8.*/{System*.dll,mscorlib.dll,netstandard.dll};do refs+=("-r:$dll");done
"$s/NetCoreRuntime/dotnet" "$s/DotNetSdkRoslyn/csc.dll" -nologo -langversion:latest -noconfig -nostdlib "${refs[@]}" -r:"$out/MonoGame.Framework.dll" -out:"$out/Host.dll" monogame/*.cs monogame/example/Guide.cs monogame/test/Host.cs
export SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy ALSOFT_DRIVERS=null HOME="$out"
"$NET8/dotnet" "$out/Host.dll"
