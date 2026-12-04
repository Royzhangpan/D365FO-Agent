<#
.SYNOPSIS
  Post-install environment readiness check for the d365fo-dev-standards skill.
.DESCRIPTION
  Verifies what Init-DevStandards.ps1 does NOT cover:
    1. Skill installed + project config (Model/Prefix/Profile) present in SKILL.md
    2. sqlcmd available
    3. DYNAMICSXREFDB reachable (Windows credentials) and reference data loaded
    4. Target Model present in XREF (with record-count sanity warning)
    5. PackagesLocalDirectory located (standard AOT specimens)
    6. source\repos workspace exists
  Exit code: 0 = all green, 1 = any MISS.
.EXAMPLE
  .\Verify-DevEnvironment.ps1
  .\Verify-DevEnvironment.ps1 -Model THK_BBG
#>
[CmdletBinding()]
param(
    [string]$Model,                                       # default: parsed from SKILL.md config
    [string]$SkillsRoot = "$env:USERPROFILE\.codebuddy\skills",
    [string]$PackagesRoot                               # auto-probed when omitted
)
$ErrorActionPreference = 'Continue'
$results = New-Object System.Collections.Generic.List[string]

function Add-Check([string]$status, [string]$text) {
    $results.Add("[$status] $text")
}

# ---------- 1. skill + project config ----------
$target   = Join-Path $SkillsRoot 'd365fo-dev-standards'
$skillMd  = Join-Path $target 'SKILL.md'
if (Test-Path $skillMd) {
    $content = Get-Content $skillMd -Raw -Encoding UTF8
    if ($content -match '(?m)^\s*-\s*\*\*Model\*\*:\s*(\S+)') {
        if (-not $Model) { $Model = $Matches[1] }
        Add-Check 'OK'   ("skill installed, Model=" + $Matches[1])
        if ($content -match '(?m)^\s*-\s*\*\*代码规范档位\*\*:\s*(\S+)') {
            Add-Check 'OK'   ("standards profile=" + $Matches[1])
        }
        else { Add-Check 'MISS' 'standards profile missing in SKILL.md - re-run Init-DevStandards.ps1' }
    }
    else {
        Add-Check 'MISS' 'project config section missing - re-run Init-DevStandards.ps1'
    }
}
else {
    Add-Check 'MISS' ("skill not installed at " + $target + " - run Init-DevStandards.ps1 first")
}

if (-not $Model) { $Model = 'HSO' }   # fall back for remaining checks

# ---------- 2. sqlcmd ----------
$sqlcmd = Get-Command sqlcmd -ErrorAction SilentlyContinue
if ($sqlcmd) { Add-Check 'OK' 'sqlcmd available' }
else         { Add-Check 'MISS' 'sqlcmd not in PATH - install SQL Server command line utilities' }

# ---------- 3/4. DYNAMICSXREFDB ----------
if ($sqlcmd) {
    $probe = & sqlcmd -S localhost -E -l 5 -h -1 -W -d DYNAMICSXREFDB -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM dbo.Modules" 2>$null
    if ($LASTEXITCODE -eq 0 -and $probe) {
        Add-Check 'OK' ("DYNAMICSXREFDB reachable, Modules=" + ($probe | Select-Object -Last 1))
        $cnt = & sqlcmd -S localhost -E -l 5 -h -1 -W -d DYNAMICSXREFDB -Q ("SET NOCOUNT ON; SELECT COUNT(*) FROM dbo.Names n JOIN dbo.Modules m ON n.ModuleId=m.Id WHERE m.Module='" + $Model + "'") 2>$null
        if ($LASTEXITCODE -eq 0 -and $cnt) {
            $cntVal = [int]($cnt | Select-Object -Last 1)
            if ($cntVal -gt 10000) { Add-Check 'OK'   ("Model '" + $Model + "' XREF entries=" + $cntVal) }
            elseif ($cntVal -gt 0) { Add-Check 'WARN' ("Model '" + $Model + "' XREF entries only " + $cntVal + " - cross-references incomplete; run a full cross-reference update in VS before relying on XREF lookups") }
            else                   { Add-Check 'MISS' ("Model '" + $Model + "' has NO XREF entries - build model with GenerateCrossReferences=True and update XREF") }
        }
        else { Add-Check 'MISS' ("XREF query for Model '" + $Model + "' failed") }
    }
    else { Add-Check 'MISS' 'DYNAMICSXREFDB not reachable (localhost / Windows auth) - restore cross-reference DB on this box' }
}

# ---------- 5. PackagesLocalDirectory ----------
if (-not $PackagesRoot) {
    foreach ($p in 'K:\AosService\PackagesLocalDirectory', 'C:\AosService\PackagesLocalDirectory', 'D:\AosService\PackagesLocalDirectory') {
        if (Test-Path $p) { $PackagesRoot = $p; break }
    }
}
if ($PackagesRoot -and (Test-Path $PackagesRoot)) {
    Add-Check 'OK' ("PackagesLocalDirectory=" + $PackagesRoot)
    if (Test-Path (Join-Path $PackagesRoot $Model)) {
        Add-Check 'OK' ("model package folder exists: " + (Join-Path $PackagesRoot $Model))
    }
    else { Add-Check 'WARN' ("no package folder '" + $Model + "' under PackagesLocalDirectory (custom models may live elsewhere)") }
}
else {
    Add-Check 'MISS' 'PackagesLocalDirectory not found - locate AosService share and re-run with -PackagesRoot'
}

# ---------- 6. source\repos ----------
if (Test-Path "$env:USERPROFILE\source\repos") { Add-Check 'OK' 'source\repos workspace exists' }
else { Add-Check 'WARN' 'source\repos not found - create when starting first project' }

# ---------- report ----------
Write-Host ''
Write-Host '=== Dev standards environment readiness ===' -ForegroundColor Cyan
foreach ($r in $results) {
    switch -Wildcard ($r) {
        '[OK]*'   { Write-Host $r -ForegroundColor Green }
        '[WARN]*' { Write-Host $r -ForegroundColor Yellow }
        default   { Write-Host $r -ForegroundColor Red }
    }
}
$miss = ($results | Where-Object { $_ -like '[MISS]*' }).Count
Write-Host ''
if ($miss -gt 0) { Write-Host ("Result: NOT READY (" + $miss + " missing item(s))") -ForegroundColor Red;  exit 1 }
else             { Write-Host 'Result: READY - you can start developing with the standards skill.'      -ForegroundColor Green }
