#!/bin/sh
set -eu
"$UE_EDITOR" "$PROJECT" -unattended -NullRHI -ExecCmds="Automation RunTests Kanti.Tiny.Reference" -TestExit="Automation Test Queue Empty" -ReportExportPath="$PWD/unreal/build/results"
