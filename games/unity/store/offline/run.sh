#!/bin/bash
# Compiles the package for desktop, web and the iOS build step, then runs Proof.cs. Needs KANTI_NET, a folder with three unpacked downloads:
#   dotnet/  https://builds.dotnet.microsoft.com/dotnet/Runtime/8.0.11/dotnet-runtime-8.0.11-osx-arm64.tar.gz
#   roslyn/  https://www.nuget.org/api/v2/package/Microsoft.Net.Compilers.Toolset/4.8.0
#   ns/      https://www.nuget.org/api/v2/package/NETStandard.Library.Ref/2.1.0
set -euo pipefail
cd "$(dirname "$0")/../.."
n=${KANTI_NET:?folder with dotnet, roslyn and ns}; out=$n/out; mkdir -p "$out"
export DOTNET_ROOT=$n/dotnet DOTNET_CLI_TELEMETRY_OPTOUT=1
csc() { "$n/dotnet/dotnet" "$n/roslyn/tasks/netcore/bincore/csc.dll" -nologo -nostdlib -langversion:9 -warnaserror- -nowarn:CS0649,CS0660,CS0661 "$@"; }
std=(); for f in "$n"/ns/ref/netstandard2.1/*.dll; do std+=("-r:$f"); done
fw=(); for f in "$n"/dotnet/shared/Microsoft.NETCore.App/*/{System*,netstandard,mscorlib,Microsoft.Win32*}.dll; do case $f in *Native*) ;; *) fw+=("-r:$f");; esac; done
p=Assets/KantiTiny
csc "${std[@]}" -target:library -out:"$out/UnityEngine.dll" store/offline/UnityStandIn.cs
for d in "" -define:UNITY_WEBGL; do
  csc "${std[@]}" -r:"$out/UnityEngine.dll" $d -target:library -out:"$out/KantiTiny.dll" $p/Runtime/*.cs
  csc "${std[@]}" -r:"$out/UnityEngine.dll" -r:"$out/KantiTiny.dll" $d -target:library -out:"$out/KantiTiny.Demo.dll" $p/Demo/Scripts/*.cs
  echo "compiled ${d:-desktop}"
done
csc "${std[@]}" -r:"$out/UnityEngine.dll" -target:library -out:"$out/KantiTiny.dll" $p/Runtime/*.cs
csc "${std[@]}" -r:"$out/UnityEngine.dll" -r:"$out/KantiTiny.dll" -target:library -out:"$out/KantiTiny.Demo.dll" $p/Demo/Scripts/*.cs
csc "${std[@]}" -define:UNITY_IOS,UNITY_EDITOR -target:library -out:"$out/ios.dll" store/offline/UnityEditorStandIn.cs $p/Editor/KantiIOS.cs && echo "compiled iOS build step"
csc "${fw[@]}" -r:"$out/UnityEngine.dll" -r:"$out/KantiTiny.dll" -r:"$out/KantiTiny.Demo.dll" -out:"$out/Proof.dll" store/offline/Proof.cs
v=$(ls "$n/dotnet/shared/Microsoft.NETCore.App"); echo "{\"runtimeOptions\":{\"framework\":{\"name\":\"Microsoft.NETCore.App\",\"version\":\"$v\"}}}" > "$out/Proof.runtimeconfig.json"
"$n/dotnet/dotnet" "$out/Proof.dll" "$PWD/$p/Runtime/Plugins/kanti.bundle" "$PWD/../test"
