# The real Flow Launcher: open it, type a sentence, press Enter, and record what the sound card plays.
param($zip)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
function Shot($name) {
  $b = [Windows.Forms.Screen]::PrimaryScreen.Bounds; $i = New-Object Drawing.Bitmap $b.Width, $b.Height
  [Drawing.Graphics]::FromImage($i).CopyFromScreen(0, 0, 0, 0, $i.Size); $i.Save("$pwd\out\$name.png")
}
$exe = Get-ChildItem flow -Recurse -Filter Flow.Launcher.exe | Sort-Object { $_.FullName.Length } -Descending | Select-Object -First 1
$data = Join-Path $exe.DirectoryName 'UserData'
New-Item -Force -ItemType Directory "$data\Plugins\KantiVoice", "$data\Settings", out | Out-Null
Expand-Archive $zip "$data\Plugins\KantiVoice" -Force
$py = (Get-Command python).Source -replace 'python.exe$', 'pythonw.exe'
@{ Hotkey = 'Alt + Space'; HideOnStartup = $true; AutoUpdates = $false; FirstLaunch = $false; ReleaseNotesVersion = '99'; HideWhenDeactivated = $false
   PluginSettings = @{ PythonExecutablePath = $py } } | ConvertTo-Json -Depth 5 | Set-Content "$data\Settings\Settings.json"
Start-Process $exe.FullName; Start-Sleep 25; Shot 'start'
$key = New-Object -ComObject WScript.Shell
$rec = Start-Process ffmpeg '-loglevel error -y -f dshow -i "audio=CABLE Output (VB-Audio Virtual Cable)" -t 24 -ac 1 -ar 24000 -f s16le out\a.raw' -PassThru -NoNewWindow
Start-Sleep 2
$key.SendKeys('% '); Start-Sleep 2; $key.SendKeys('say Your parcel is next to the plant.'); Start-Sleep 4; Shot 'flow'
$key.SendKeys('{ENTER}'); Start-Sleep 5
$key.SendKeys('% '); Start-Sleep 2; $key.SendKeys('^a'); $key.SendKeys('say Tea is ready'); Start-Sleep 3; $key.SendKeys('{DOWN}'); Start-Sleep 1; Shot 'save'; $key.SendKeys('{ENTER}'); Start-Sleep 3
Set-Clipboard 'The kettle has finished. Your tea is ready.'
$rec.WaitForExit()
Get-ChildItem $data\Logs -Recurse -Filter *.txt -ErrorAction SilentlyContinue | Get-Content | Select-String 'Kanti|python' | Select-Object -Last 15
$wav = Join-Path $HOME 'Desktop\Tea is ready.wav'
"saved: $((Get-Item $wav).Length) bytes"
python test\heard.py out\a.raw 1.5
if ($LASTEXITCODE) { throw 'silent' }
'Flow Launcher: PASS'
