#!/bin/sh
# Needs the .NET 8 SDK. Packs the library, installs it in a new program and runs that with a silent sound driver.
set -eu
cd "$(dirname "$0")/.."
here=$(pwd -W 2>/dev/null || pwd)  # on Windows a path that .NET can read
data=$here/test; [ -f "$data/sentences.txt" ] || data=$here/../test
rm -rf build src/bin src/obj test/bin test/obj example/bin example/obj
dotnet pack src -c Release -o build/packages -v q --nologo
cat > build/nuget.config <<END
<configuration>
  <packageSources><clear /><add key="local" value="$here/build/packages" /><add key="nuget.org" value="https://api.nuget.org/v3/index.json" /></packageSources>
  <packageSourceMapping>
    <packageSource key="local"><package pattern="Kanti.MonoGame" /></packageSource>
    <packageSource key="nuget.org"><package pattern="*" /></packageSource>
  </packageSourceMapping>
</configuration>
END
NUGET_PACKAGES=$here/build/cache dotnet build test -c Release -v q --nologo -p:RestoreConfigFile="$here/build/nuget.config"
dotnet build example -c Release -v q --nologo
ALSOFT_DRIVERS=null SDL_AUDIODRIVER=dummy dotnet test/bin/Release/net8.0/Check.dll "$data"
