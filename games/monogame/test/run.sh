#!/bin/sh
# Needs the .NET 8 SDK. Packs the library, installs it in a new program and runs that with a silent sound driver.
set -eu
cd "$(dirname "$0")/.."
here=$(pwd -W 2>/dev/null || pwd)  # on Windows a path that .NET can read
data=$here/test; [ -f "$data/sentences.txt" ] || data=$here/../test
rm -rf build src/bin src/obj test/bin test/obj example/bin example/obj
dotnet pack src -c Release -o build/packages -v q --nologo
NUGET_PACKAGES=$here/build/cache dotnet build test -c Release -v q --nologo -p:RestoreSources="$here/build/packages%3Bhttps://api.nuget.org/v3/index.json"
dotnet build example -c Release -v q --nologo
ALSOFT_DRIVERS=null SDL_AUDIODRIVER=dummy dotnet test/bin/Release/net8.0/Check.dll "$data"
