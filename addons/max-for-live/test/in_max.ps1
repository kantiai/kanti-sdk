# Installs Max 9, opens a patch with kanti.say and records what comes out. Then opens the Max for Live device.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
function Shot($name) { $b = [Windows.Forms.Screen]::PrimaryScreen.Bounds; $i = New-Object Drawing.Bitmap $b.Width, $b.Height
  [Drawing.Graphics]::FromImage($i).CopyFromScreen(0, 0, 0, 0, $i.Size); $i.Save("$pwd\out\$name.png") }
New-Item -Force -ItemType Directory out | Out-Null
choco install ffmpeg -y --no-progress | Select-Object -Last 1
curl.exe -sSfLo max.zip https://downloads.cdn.cycling74.com/max9/Max922_261208.zip
7z x max.zip -omax -y | Select-Object -Last 3
$setup = Get-ChildItem max -Recurse -Include *.msi, *.exe | Select-Object -First 1; $setup.FullName
if ($setup.Extension -eq '.msi') { Start-Process msiexec "/i `"$($setup.FullName)`" /qn" -Wait } else { $p = Start-Process $setup.FullName '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP- /LOG=out\setup.log' -PassThru; if (-not $p.WaitForExit(600000)) { Shot 'setup'; Get-Content out\setup.log -Tail 20; throw 'the setup did not end' } }
$max = Get-ChildItem "$env:ProgramFiles\Cycling '74" -Recurse -Filter Max.exe | Select-Object -First 1; $max.FullName
if (-not $max) { Get-Content out\setup.log -Tail 20; throw 'Max is not there' }
$to = "$HOME\Documents\Max 9\Packages\Kanti Voice"; New-Item -Force -ItemType Directory $to | Out-Null
Copy-Item -Recurse -Force package-info.json, patchers, help, javascript, devices $to
python test\in_max.py "$pwd\out\test.maxpat" "$pwd\out\max.wav"
Start-Process $max.FullName "`"$pwd\out\test.maxpat`""
foreach ($n in 1..4) { Start-Sleep 10; Shot "max-$n" }
Start-Process $max.FullName "`"$to\help\kanti.say.maxhelp`""; Start-Sleep 8; Shot 'help'
Start-Process $max.FullName "`"$to\devices\Kanti Voice.amxd`""; Start-Sleep 8; Shot 'device'
Add-Type -Namespace U -Name Mouse -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y); [DllImport("user32.dll")] public static extern void mouse_event(int f, int x, int y, int d, int e);'
$rec = Start-Process ffmpeg '-loglevel error -y -f dshow -i "audio=CABLE Output (VB-Audio Virtual Cable)" -t 8 -ac 1 -ar 24000 out\device.wav' -PassThru -NoNewWindow; Start-Sleep 3
[U.Mouse]::SetCursorPos(180, 263) | Out-Null; Start-Sleep -Milliseconds 300; [U.Mouse]::mouse_event(2, 0, 0, 0, 0); Start-Sleep -Milliseconds 80; [U.Mouse]::mouse_event(4, 0, 0, 0, 0)
$rec.WaitForExit(); Shot 'device-said'
Get-ChildItem "$env:APPDATA\Cycling '74" -Recurse -Include *.log, *.txt | Copy-Item -Destination out
python test\heard.py out\max.wav 3 3.6; if ($LASTEXITCODE) { throw 'not the whole text' }
python test\heard.py out\device.wav 1 1; if ($LASTEXITCODE) { throw 'the device did not speak' }
'Max: PASS'
