# Installs Max 9, opens a patch with kanti.say and records what comes out. Then opens the Max for Live device.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
function Shot($name) { $b = [Windows.Forms.Screen]::PrimaryScreen.Bounds; $i = New-Object Drawing.Bitmap $b.Width, $b.Height
  [Drawing.Graphics]::FromImage($i).CopyFromScreen(0, 0, 0, 0, $i.Size); $i.Save("$pwd\out\$name.png") }
New-Item -Force -ItemType Directory out | Out-Null
curl.exe -sSfLo max.zip https://downloads.cdn.cycling74.com/max9/Max922_261208.zip
7z x max.zip -omax -y | Select-Object -Last 3
$setup = Get-ChildItem max -Recurse -Include *.msi, *.exe | Select-Object -First 1; $setup.FullName
if ($setup.Extension -eq '.msi') { Start-Process msiexec "/i `"$($setup.FullName)`" /qn" -Wait } else { Start-Process $setup.FullName '/quiet /norestart' -Wait }
$max = Get-ChildItem "$env:ProgramFiles\Cycling '74" -Recurse -Filter Max.exe | Select-Object -First 1; $max.FullName
$to = "$HOME\Documents\Max 9\Packages\Kanti Voice"; New-Item -Force -ItemType Directory $to | Out-Null
Copy-Item -Recurse -Force package-info.json, patchers, help, javascript, devices $to
python test\in_max.py "$pwd\out\test.maxpat" "$pwd\out\max.wav"
Start-Process $max.FullName "`"$pwd\out\test.maxpat`""
foreach ($n in 1..6) { Start-Sleep 10; Shot "max-$n" }
Start-Process $max.FullName "`"$to\help\kanti.say.maxhelp`""; Start-Sleep 8; Shot 'help'
Start-Process $max.FullName "`"$to\devices\Kanti Voice.amxd`""; Start-Sleep 8; Shot 'device'
Get-ChildItem "$env:APPDATA\Cycling '74" -Recurse -Include *.log, *.txt | Copy-Item -Destination out
python test\heard.py out\max.wav 3
