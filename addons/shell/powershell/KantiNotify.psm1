# PowerShell module for Kanti Tiny offline speech and long-command alerts

$Script:KantiSampleRate = 24000
$Script:KantiDefaultSeed = 0x5EED1234
$own = Join-Path $PSScriptRoot '../bin/windows-x86_64/kanti-tts.exe'
$Script:KantiCli = if ($env:KANTI_BIN) { $env:KANTI_BIN } elseif (($env:OS -eq 'Windows_NT') -and (Test-Path $own)) { $own } else { "kanti-tts" }

function Send-KantiSpeech {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, Position = 0)]
        [string]$Text,
        [uint32]$Seed = 0x5EED1234,
        [string]$OutWav
    )
    $trimmed = $Text.Trim()
    if ([string]::IsNullOrWhiteSpace($trimmed)) {
        throw [System.ArgumentException]::new("KantiEmptyTextError: Text to speak must not be empty.")
    }
    $target = if ($OutWav) { $OutWav } else { Join-Path ([System.IO.Path]::GetTempPath()) ("kanti-ps-" + [Guid]::NewGuid().ToString("N") + ".wav") }
    $seedHex = ("0x{0:X}" -f $Seed)
    $OutputEncoding = New-Object System.Text.UTF8Encoding $false # Windows PowerShell would send plain ASCII
    $trimmed | & $Script:KantiCli --stdin -o $target --seed $seedHex
    if ($LASTEXITCODE -ne 0) {
        throw "KantiSynthesisError: kanti-tts exited with code $LASTEXITCODE"
    }
    if (-not $OutWav) {
        $player = $null
        try {
            $player = New-Object System.Media.SoundPlayer $target
            $player.PlaySync()
        } finally {
            if ($player) { $player.Dispose() }
            Remove-Item -LiteralPath $target -Force -ErrorAction SilentlyContinue
        }
    }
    return $target
}

function Invoke-KantiNotify {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [scriptblock]$Command,
        [string]$Label = "Command",
        [double]$MinSeconds = 0
    )
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $failed = $false
    try {
        & $Command
        if ($LASTEXITCODE -and $LASTEXITCODE -ne 0) { $failed = $true }
    } catch {
        $failed = $true
        throw
    } finally {
        $sw.Stop()
        if ($sw.Elapsed.TotalSeconds -ge $MinSeconds) {
            $secs = [Math]::Max(1, [int][Math]::Round($sw.Elapsed.TotalSeconds))
            $unit = if ($secs -eq 1) { "second" } else { "seconds" }
            $msg = if ($failed) { "$Label failed after $secs $unit." } else { "$Label finished in $secs $unit." }
            Start-Job -ScriptBlock {
                param($modPath, $m, $cliPath)
                if ($cliPath) { $env:KANTI_BIN = $cliPath }
                Import-Module $modPath
                Send-KantiSpeech -Text $m | Out-Null
            } -ArgumentList $PSCommandPath, $msg, $Script:KantiCli | Out-Null
        }
    }
}

Export-ModuleMember -Function Send-KantiSpeech, Invoke-KantiNotify
