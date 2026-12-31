$ErrorActionPreference = 'Stop'

$arm = $env:PROCESSOR_ARCHITECTURE -eq 'ARM64' -or $env:PROCESSOR_ARCHITEW6432 -eq 'ARM64'
$name = if ($arm) { 'kanti-1.0.1-windows-arm64' } else { 'kanti-1.0.1-windows-x64' }
$sum = if ($arm) {
  '5690ba7be05e663186dcc690d90249e28deebaca25fb4c71b98d23e1d023e515'
} else {
  'e98b79dc8c7ede9bd8e61b2286bee9046048b5d4e07831e666b863a85853cc5a'
}

# Chocolatey makes the command "kanti" for the program it finds in this folder.
Install-ChocolateyZipPackage -PackageName $env:ChocolateyPackageName `
  -Url64bit "https://github.com/kantiai/kanti-sdk/releases/download/cli-v1.0.1/$name.zip" -Checksum64 $sum -ChecksumType64 'sha256' `
  -UnzipLocation (Split-Path -Parent $MyInvocation.MyCommand.Definition)
