<#
.SYNOPSIS
  Initialize the d365fo-coding-experience knowledge base on a target machine.
.DESCRIPTION
  Installs to <KnowledgeRoot>\d365fo-coding-experience (existing folder backed up first),
  then verifies the isolation declaration is present in README.md so the agent on the
  target machine knows this content is reference-only, NOT part of dev standards.
  No interactive prompts needed - this package carries no mandatory rules.
.EXAMPLE
  .\Init-CodingExperience.ps1 -ZipPath .\d365fo-coding-experience_20261203_1000.zip
  .\Init-CodingExperience.ps1 -SourceDir D:\knowledge\d365fo-coding-experience
#>
[CmdletBinding()]
param(
    [string]$ZipPath,
    [string]$SourceDir,
    [string]$KnowledgeRoot = "$env:USERPROFILE\.codebuddy\knowledge",
    [switch]$NoBackup
)
$ErrorActionPreference = 'Stop'
$targetName = 'd365fo-coding-experience'
$target     = Join-Path $KnowledgeRoot $targetName

# ---------- 1. resolve & unpack source ----------
$srcDir = $null
if ($SourceDir) {
    $srcDir = $SourceDir
}
elseif ($ZipPath) {
    if (-not (Test-Path $ZipPath)) { throw "Zip not found: $ZipPath" }
    $tmp = Join-Path $env:TEMP "d365fo-exp-init_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
    New-Item -ItemType Directory -Path $tmp | Out-Null
    Expand-Archive -Path $ZipPath -DestinationPath $tmp
    $hit = Get-ChildItem $tmp -Recurse -Filter 'README.md' | Select-Object -First 1
    if (-not $hit) { throw "README.md not found inside the zip." }
    $srcDir = $hit.DirectoryName
}
else { throw "Provide -ZipPath or -SourceDir." }

# ---------- 2. backup existing, then install ----------
if (Test-Path $target) {
    $backup = "$target.backup_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
    if (-not $NoBackup) {
        Copy-Item $target $backup -Recurse
        Write-Host "Backed up existing knowledge base -> $backup" -ForegroundColor Yellow
    }
}
New-Item -ItemType Directory -Path $KnowledgeRoot -Force | Out-Null
$null = robocopy $srcDir $target /MIR /NFL /NDL /NJH /NJS
if ($LASTEXITCODE -ge 8) { throw "robocopy failed with exit code $LASTEXITCODE" }
Write-Host "Installed -> $target" -ForegroundColor Green

# ---------- 3. verify isolation declaration ----------
$readmePath = Join-Path $target 'README.md'
$readme     = Get-Content $readmePath -Raw -Encoding UTF8
if ($readme -notmatch '隔离声明') {
    Add-Content -Path $readmePath -Encoding UTF8 -Value "`n> 隔离声明：本库仅作编码过程参考，与 d365fo-dev-standards 开发体系完全隔离；不进规范、不随标准包分发、引用时不得当作规则依据。"
    Write-Host 'Isolation declaration was missing - appended automatically.' -ForegroundColor Yellow
}
Write-Host ''
Write-Host 'Coding experience knowledge base installed (reference-only).' -ForegroundColor Green
Write-Host 'Isolation: not part of d365fo-dev-standards; conflicts resolve in favor of standards.'
