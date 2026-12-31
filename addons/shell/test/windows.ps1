$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\powershell\KantiNotify.psd1" -Force
$want = Get-Content "$PSScriptRoot\expected.txt"; $i = 0
foreach ($line in Get-Content "$PSScriptRoot\sentences.txt" -Encoding UTF8) {
    $wav = Send-KantiSpeech $line -OutWav "$env:TEMP\kanti test.wav"
    $n = ((Get-Item $wav).Length - 44) / 2
    if ($n -ne [int]$want[$i].Split(' ')[1]) { throw "sentence $($i + 1): $n samples" }
    $i++
}
"$i of 50 sentences have the right length"
try { Send-KantiSpeech '  '; throw 'empty text was accepted' } catch { if ("$_" -match 'accepted') { throw } }
$null = Invoke-KantiNotify { 'work' } -Label 'Tests'
$job = Get-Job | Wait-Job -Timeout 30
if (-not $job) { throw 'the voice did not finish' }
"PASS $($PSVersionTable.PSVersion)"
