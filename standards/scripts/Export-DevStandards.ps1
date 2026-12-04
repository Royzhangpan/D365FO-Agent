<#
.SYNOPSIS
  Export the d365fo-dev-standards skill package (SKILL.md + references + assets + scripts) as a zip.
.DESCRIPTION
  Staging-copy keeps the original skill folder untouched; a manifest.json with
  export date / file count is added into the zip root.
.EXAMPLE
  .\Export-DevStandards.ps1                          # -> Desktop\standards_YYYYMMDD_HHmm.zip
  .\Export-DevStandards.ps1 -Destination D:\pkg
#>
[CmdletBinding()]
param(
    [string]$Destination = "$env:USERPROFILE\Desktop",
    [string]$SourceRoot                       # default: skill root (parent of scripts dir)
)
$ErrorActionPreference = 'Stop'

$skillRoot = if ($SourceRoot) { $SourceRoot } else { Split-Path -Parent $PSScriptRoot }
if (-not (Test-Path (Join-Path $skillRoot 'SKILL.md'))) {
    throw "SKILL.md not found under '$skillRoot'. Pass -SourceRoot explicitly."
}

$stamp    = Get-Date -Format 'yyyyMMdd_HHmm'
$zipPath  = Join-Path $Destination "d365fo-dev-standards_$stamp.zip"
$staging  = Join-Path $env:TEMP "d365fo-export_$stamp"

# 1. staging copy (SKILL.md / references / assets / scripts)
if (Test-Path $staging) { Remove-Item $staging -Recurse -Force }
New-Item -ItemType Directory -Path $staging | Out-Null
Copy-Item (Join-Path $skillRoot 'SKILL.md')   $staging
foreach ($dir in 'references', 'assets', 'scripts') {
    $src = Join-Path $skillRoot $dir
    if (Test-Path $src) { Copy-Item $src (Join-Path $staging $dir) -Recurse }
}

# 2. manifest
$files = Get-ChildItem $staging -Recurse -File
@{
    ExportDate = $stamp
    FileCount  = $files.Count
    Source     = $skillRoot
    Version    = '1.0'
    Contents   = @('SKILL.md', 'references\*', 'assets\*', 'scripts\*')
} | ConvertTo-Json | Set-Content (Join-Path $staging 'manifest.json') -Encoding UTF8

# 3. zip
if (-not (Test-Path $Destination)) { New-Item -ItemType Directory -Path $Destination | Out-Null }
if (Test-Path $zipPath)            { Remove-Item $zipPath -Force }
Compress-Archive -Path (Join-Path $staging '*') -DestinationPath $zipPath
Remove-Item $staging -Recurse -Force

Write-Host ''
Write-Host "Exported : $zipPath"          -ForegroundColor Green
Write-Host "Files    : $($files.Count)"
Write-Host 'Next step: on the target machine run  .\Init-DevStandards.ps1 -ZipPath <this zip>'
