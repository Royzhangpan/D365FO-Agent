<#
.SYNOPSIS
  Export the d365fo-coding-experience knowledge base (README + topic notes + scripts) as a zip.
.DESCRIPTION
  Fully independent from the d365fo-dev-standards package (isolation rule).
  The zip is self-contained: it carries its own Export/Init scripts so the
  target machine can re-export after adding notes.
.EXAMPLE
  .\Export-CodingExperience.ps1
  .\Export-CodingExperience.ps1 -Destination D:\pkg
#>
[CmdletBinding()]
param(
    [string]$Destination = "$env:USERPROFILE\Desktop",
    [string]$SourceRoot                        # default: experience root (parent of scripts dir)
)
$ErrorActionPreference = 'Stop'

$expRoot = if ($SourceRoot) { $SourceRoot } else { Split-Path -Parent $PSScriptRoot }
if (-not (Test-Path (Join-Path $expRoot 'README.md'))) {
    throw "README.md not found under '$expRoot'. Pass -SourceRoot explicitly."
}

$stamp   = Get-Date -Format 'yyyyMMdd_HHmm'
$zipPath = Join-Path $Destination "d365fo-coding-experience_$stamp.zip"
$staging = Join-Path $env:TEMP "d365fo-exp-export_$stamp"

if (Test-Path $staging) { Remove-Item $staging -Recurse -Force }
New-Item -ItemType Directory -Path $staging | Out-Null
Copy-Item (Join-Path $expRoot 'README.md') $staging
Get-ChildItem $expRoot -File -Filter '*.md' |
    Where-Object { $_.Name -ne 'README.md' } |
    Copy-Item -Destination $staging
if (Test-Path (Join-Path $expRoot 'scripts')) {
    Copy-Item (Join-Path $expRoot 'scripts') (Join-Path $staging 'scripts') -Recurse
}
if (Test-Path (Join-Path $expRoot 'code')) {
    Copy-Item (Join-Path $expRoot 'code') (Join-Path $staging 'code') -Recurse
}

$files = Get-ChildItem $staging -Recurse -File
@{
    ExportDate  = $stamp
    FileCount   = $files.Count
    Source      = $expRoot
    Version     = '1.0'
    PackageType = 'coding-experience (reference-only, isolated from dev standards)'
} | ConvertTo-Json | Set-Content (Join-Path $staging 'manifest.json') -Encoding UTF8

if (-not (Test-Path $Destination)) { New-Item -ItemType Directory -Path $Destination | Out-Null }
if (Test-Path $zipPath)            { Remove-Item $zipPath -Force }
Compress-Archive -Path (Join-Path $staging '*') -DestinationPath $zipPath
Remove-Item $staging -Recurse -Force

Write-Host ''
Write-Host "Exported : $zipPath" -ForegroundColor Green
Write-Host "Files    : $($files.Count)"
Write-Host 'Next step: on the target machine run  .\Init-CodingExperience.ps1 -ZipPath <this zip>'
