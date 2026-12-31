#!/bin/bash
set -eu
r=${RESOURCES:?Set RESOURCES to Unity.app/Contents/Resources}
s=$r/Scripting
m=$s/MonoBleedingEdge
d=$s/Managed/UnityEngine
n=$r/PackageManager/BuiltInPackages/com.unity.ext.nunit/net40/unity-custom
o=unity/build
mkdir -p "$o"
export MONO_PATH="$d:$n:$s/Managed"
compiler=("$m/bin/mono" "$m/lib/mono/4.5/csc.exe" -nologo -langversion:latest -r:"$d/UnityEngine.CoreModule.dll" -r:"$d/UnityEngine.AudioModule.dll" -r:"$d/UnityEngine.SharedInternalsModule.dll" -r:"$m/lib/mono/4.5/Facades/netstandard.dll")
src=(unity/Assets/KantiTiny/{Runtime,Demo/Scripts}/*.cs)
pkg=unity/Assets/KantiTiny
"${compiler[@]}" -target:library -out:"$o/KantiTiny.dll" "$pkg"/Runtime/*.cs
"${compiler[@]}" -target:library -out:"$o/KantiTiny.Demo.dll" -r:"$o/KantiTiny.dll" "$pkg"/Demo/Scripts/*.cs
"${compiler[@]}" -out:"$o/fixture.exe" -define:KANTI_STANDALONE -r:"$n/nunit.framework.dll" -r:"$o/KantiTiny.dll" unity/test/VoiceTests.cs unity/test/RunFixture.cs
"${compiler[@]}" -out:"$o/proof.exe" "${src[@]}" unity/test/MonoProof.cs
"${compiler[@]}" -target:library -define:UNITY_WEBGL -out:"$o/web.dll" "${src[@]}"
"${compiler[@]}" -target:library -r:"$n/nunit.framework.dll" -r:"$s/Managed/UnityEditor.dll" -r:"$s/Managed/UnityEngine/UnityEngine.dll" -out:"$o/tests.dll" "${src[@]}" unity/test/VoiceTests.cs unity/test/Export.cs
"${compiler[@]}" -target:library -define:UNITY_EDITOR,UNITY_IOS -r:"$s/Managed/UnityEditor.dll" -r:"$s/Managed/UnityEngine/UnityEngine.dll" -out:"$o/ios-export.dll" unity/Assets/KantiTiny/Editor/KantiIOS.cs
echo '<configuration><dllmap dll="kanti" target="'"$PWD"'/unity/Assets/KantiTiny/Runtime/Plugins/kanti.bundle"/></configuration>' > "$o/proof.exe.config"
"$m/bin/mono" "$o/proof.exe"
cp "$o/proof.exe.config" "$o/KantiTiny.dll.config"
"$m/bin/mono" "$o/fixture.exe"
