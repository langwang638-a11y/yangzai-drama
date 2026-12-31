[CmdletBinding()]
param([Parameter(Mandatory)][string]$Destination)
$ErrorActionPreference = 'Stop'
$source = 'https://github.com/zhongfly/mpv-winbuild/releases/download/2026-12-31-26d96d4092/mpv-dev-lgpl-x86_64-20261231-git-26d96d4092.7z'
$expected = '701a6a094c39c90fb9d85b6a5c01bf43f2f0b01529b8c5fc6e27ea8ceeaffbe7'
$tempDir = New-Item -ItemType Directory -Path (Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString()))
try {
  $archive = Join-Path $tempDir 'dev.7z'
  Invoke-WebRequest $source -OutFile $archive
  if ((Get-FileHash $archive).Hash -ne $expected) { throw 'libmpv archive SHA-256 mismatch' }
  if (Get-Command 7z -ErrorAction SilentlyContinue) {
    & 7z x $archive "-o$tempDir" -y | Out-Null
  } else {
    & tar.exe -xf $archive -C $tempDir.FullName
  }
  if ($LASTEXITCODE) { throw 'libmpv extraction failed' }
  $dll = @(Get-ChildItem $tempDir -Filter libmpv-2.dll -File -Recurse)
  if ($dll.Count -ne 1) { throw 'Expected exactly one libmpv-2.dll' }
  New-Item -ItemType Directory -Force -Path $Destination | Out-Null
  Copy-Item -LiteralPath $dll[0].FullName -Destination $Destination
  Write-Output "Archive SHA256 $expected"
  Get-FileHash -LiteralPath $dll[0].FullName | Format-List
  Get-ChildItem $tempDir -Recurse -File | ForEach-Object { $_.FullName.Substring($tempDir.FullName.Length + 1) }
} finally {
  Remove-Item -LiteralPath $tempDir.FullName -Recurse -Force
}
