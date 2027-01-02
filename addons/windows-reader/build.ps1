# Builds KantiReader.exe for x64 and ARM64 and one Store bundle. Needs Visual Studio with clang and the Windows SDK.
# For the Store, pass the three values from Partner Center, Product identity:  build.ps1 -Name ... -Publisher 'CN=...' -Shown '...'
param($Name = 'KantiAI.KantiReader', $Publisher = 'CN=Kanti AI', $Shown = 'Kanti AI')
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -property installationPath
$kit = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin\10.*\x64\makeappx.exe" | Sort-Object FullName | Select-Object -Last 1 -ExpandProperty DirectoryName
python package\pictures.py
New-Item -ItemType Directory -Force build\msix | Out-Null
foreach ($a in 'x64', 'arm64') {
    $dir = "build\$a"; New-Item -ItemType Directory -Force "$dir\Assets", "build\obj-$a" | Out-Null
    $env1, $target = if ($a -eq 'x64') { 'x64', 'x86_64' } else { 'x64_arm64', 'aarch64' }
    $c = "`"$kit\rc.exe`" /nologo /Isrc /fo build\$a.res src\reader.rc && " +
         "clang-cl --target=$target-pc-windows-msvc /nologo /O2 /MT /DNDEBUG /DKANTI_STATIC /D_CRT_SECURE_NO_WARNINGS -Wall -Wno-unused -Wno-deprecated-declarations -Wno-c++98-compat /clang:-ffp-contract=off " +
         "/DKT_WEIGHTS=\`"kt_weights.h\`" /Inative /Iengine src\reader.c native\kanti_lib.c engine\kt.c engine\g2p.c build\$a.res /Fobuild\obj-$a\ /Fe$dir\KantiReader.exe " +
         "/link /SUBSYSTEM:WINDOWS user32.lib gdi32.lib comctl32.lib comdlg32.lib shell32.lib winmm.lib"
    cmd /c "`"$vs\VC\Auxiliary\Build\vcvarsall.bat`" $env1 >nul && set PATH=$vs\VC\Tools\Llvm\x64\bin;C:\Program Files\LLVM\bin;%PATH% && $c"
    if ($LASTEXITCODE) { throw "the $a build failed" }
    Copy-Item package\Assets\* "$dir\Assets"; Copy-Item LICENSE, NOTICE, CMUDICT-LICENSE $dir
    (Get-Content package\AppxManifest.xml -Raw).Replace('@NAME@', $Name).Replace('@PUBLISHER@', $Publisher).Replace('@SHOWN@', $Shown).Replace('@ARCH@', $a) | Set-Content "$dir\AppxManifest.xml" -Encoding utf8
    & "$kit\makepri.exe" createconfig /cf build\pri.xml /dq en-US /o | Out-Null
    & "$kit\makepri.exe" new /pr $dir /cf build\pri.xml /of "$dir\resources.pri" /mn "$dir\AppxManifest.xml" /o | Out-Null
    & "$kit\makeappx.exe" pack /o /d $dir /p "build\msix\KantiReader-$a.msix" | Select-Object -Last 1
    if ($LASTEXITCODE) { throw "the $a package failed" }
}
& "$kit\makeappx.exe" bundle /o /bv 1.1.0.0 /d build\msix /p build\KantiReader-1.1.0.msixbundle | Select-Object -Last 1
if ($LASTEXITCODE) { throw 'the bundle failed' }
Get-Item build\*.msixbundle, build\*\*.exe | Format-Table FullName, Length
