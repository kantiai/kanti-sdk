# The app the way the Store installs it: sign the bundle with a throwaway certificate, install it, use it with keys and mouse, record the sound card.
param([switch]$Silent)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing, UIAutomationClient, UIAutomationTypes
New-Item -Force -ItemType Directory out | Out-Null
$script:shot = 0
function Shot($name) {
  $b = [Windows.Forms.Screen]::PrimaryScreen.Bounds; $i = New-Object Drawing.Bitmap $b.Width, $b.Height
  [Drawing.Graphics]::FromImage($i).CopyFromScreen(0, 0, 0, 0, $i.Size); $script:shot++; $i.Save("$pwd\out\$($script:shot)-$name.png")
}
function Find($root, $name, $scope = 'Descendants') {
  $c = New-Object Windows.Automation.PropertyCondition ([Windows.Automation.AutomationElement]::NameProperty), $name
  foreach ($n in 1..40) { $e = $root.FindFirst($scope, $c); if ($e) { return $e }; Start-Sleep -Milliseconds 250 }
  Shot 'problem'; throw "no '$name' on the screen"
}
function Press($name) { (Find $app $name).GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke() }
function Marked { $box = $app.FindFirst('Descendants', (New-Object Windows.Automation.PropertyCondition ([Windows.Automation.AutomationElement]::ControlTypeProperty), ([Windows.Automation.ControlType]::Document)))
  $box.GetCurrentPattern([Windows.Automation.TextPattern]::Pattern).GetSelection()[0].GetText(-1) }

$kit = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin\10.*\x64\signtool.exe" | Sort-Object FullName | Select-Object -Last 1 -ExpandProperty FullName
$cert = New-SelfSignedCertificate -Type Custom -Subject 'CN=Kanti AI' -KeyUsage DigitalSignature -FriendlyName test -CertStoreLocation Cert:\CurrentUser\My -TextExtension @('2.5.29.37={text}1.3.6.1.5.5.7.3.3', '2.5.29.19={text}')
[IO.File]::WriteAllBytes("$pwd\build\test.cer", $cert.Export("Cert"))
certutil -addstore TrustedPeople build\test.cer | Select-Object -Last 1
Copy-Item build\KantiReader-1.1.0.msixbundle build\signed.msixbundle -Force
& $kit sign /fd SHA256 /sha1 $cert.Thumbprint build\signed.msixbundle | Select-Object -Last 2
if (Get-Command powershell -ErrorAction SilentlyContinue) { powershell -NoProfile -Command "Add-AppxPackage -Path build\signed.msixbundle; Get-AppxPackage KantiAI.KantiReader | Format-List Name, Version, Architecture, PackageFamilyName" }
$family = powershell -NoProfile -Command "(Get-AppxPackage KantiAI.KantiReader).PackageFamilyName"
if (-not $family) { throw 'not installed' }

$key = New-Object -ComObject WScript.Shell
if ($Silent) { # GitHub's ARM machine still shows the first questions of Windows.
  foreach ($name in 'Next', 'Accept', 'Next', 'Accept', 'Next', 'Accept', 'Next', 'Accept') {
    $e = [Windows.Automation.AutomationElement]::RootElement.FindFirst('Descendants', (New-Object Windows.Automation.PropertyCondition ([Windows.Automation.AutomationElement]::NameProperty), $name))
    if ($e) { try { $e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke() } catch { "$name : $_" }; Start-Sleep 3 }
  }
  Get-Process WWAHost, UserOOBEBroker, WebExperienceHostApp -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2
  $key.SendKeys('{ESC}'); Get-Process msedge -ErrorAction SilentlyContinue | Stop-Process -Force; (New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep 2; Shot 'desktop'
}
Start-Process "shell:AppsFolder\$family!Reader"; Start-Sleep 4
$app = Find ([Windows.Automation.AutomationElement]::RootElement) 'Kanti Reader' 'Children'
Add-Type -Namespace U -Name Mouse -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y); [DllImport("user32.dll")] public static extern void mouse_event(int f, int x, int y, int d, int e);'
if ($Silent) { Get-Process msedge -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 1 }
$r = $app.Current.BoundingRectangle; [U.Mouse]::SetCursorPos($r.X + $r.Width / 2, $r.Y + $r.Height / 2) | Out-Null; [U.Mouse]::mouse_event(2, 0, 0, 0, 0); [U.Mouse]::mouse_event(4, 0, 0, 0, 0)
Start-Sleep 1; Shot 'start'
Set-Clipboard "Your parcel is next to the plant. The kettle has finished, and the tea is ready.`r`n`r`nMeet Dr. Lee at 5:30 pm. Bring the blue folder!`r`nThe last bus leaves at ten."
$key.SendKeys('^v'); Start-Sleep 1
if (-not $Silent) {
  $key.SendKeys('^{HOME}'); Start-Sleep 1
  $rec = Start-Process ffmpeg '-loglevel error -y -f dshow -i "audio=CABLE Output (VB-Audio Virtual Cable)" -t 26 -ac 1 -ar 24000 -f s16le out\a.raw' -PassThru -NoNewWindow
  Start-Sleep 3
  $key.SendKeys('{F5}'); Start-Sleep -Milliseconds 1200
  $first = Marked; "marked first: $first"
  Start-Sleep -Milliseconds 3000; Shot 'reading'
  $next = Marked; "marked next: $next"
  if ($first -ne 'Your parcel is next to the plant.' -or $next -ne 'The kettle has finished, and the tea is ready.') { throw 'the wrong sentence is marked' }
  Start-Sleep 9
  $key.SendKeys('^{HOME}'); $key.SendKeys('{F5}'); Start-Sleep 2; $key.SendKeys('{ESC}'); Start-Sleep -Milliseconds 500; Shot 'stopped'
  if ((Find $app 'Read').Current.IsEnabled -ne $true) { throw 'Esc did not stop it' }
  $rec.WaitForExit()
}
Remove-Item "$HOME\Documents\tea.wav" -ErrorAction SilentlyContinue
$key.SendKeys('^s'); Start-Sleep 3; $key.SendKeys("$HOME\Documents\tea.wav"); Shot 'save'; $key.SendKeys('{ENTER}'); Start-Sleep 6; Shot 'saved'
$wav = Get-Item "$HOME\Documents\tea.wav"; "saved: $($wav.Length) bytes"
Copy-Item $wav out\tea.wav
python test\check.py out\tea.wav; if ($LASTEXITCODE) { throw 'the saved file is wrong' }
$app.GetCurrentPattern([Windows.Automation.WindowPattern]::Pattern).Close(); Start-Sleep 1
if (Get-Process KantiReader -ErrorAction SilentlyContinue) { throw 'the window did not close' }
if (-not $Silent) { python test\heard.py out\a.raw 9; if ($LASTEXITCODE) { throw 'silent' } }
powershell -NoProfile -Command "Get-AppxPackage KantiAI.KantiReader | Remove-AppxPackage"
'Kanti Reader: PASS'
