<#
.SYNOPSIS
  Initialize the d365fo-dev-standards skill into a project environment.
.DESCRIPTION
  1. Unpack (zip) or copy (dir) the skill package to <SkillsRoot>\d365fo-dev-standards
     (existing folder is backed up first).
  2. AFTER installation, confirm with the user:
       - which Model the project uses          (written as object prefix too)
       - whether HSO default code standards apply   (HSO | Minimal profile)
     The answers are written into SKILL.md as a generated section so the agent
     follows them in every later session. Answers given via -Model/-Prefix/-Profile
     skip the interactive prompts (agent-driven mode).
.EXAMPLE
  .\Init-DevStandards.ps1 -ZipPath .\d365fo-dev-standards_20261202_1000.zip
  .\Init-DevStandards.ps1 -ZipPath .\pkg.zip -Model HSO -Profile HSO   # non-interactive
#>
[CmdletBinding()]
param(
    [string]$ZipPath,
    [string]$SourceDir,                                   # alternative to -ZipPath
    [string]$SkillsRoot = "$env:USERPROFILE\.codebuddy\skills",
    [string]$Model,                                       # e.g. HSO / THK_BBG
    [string]$Prefix,                                      # object prefix, default: first part of Model
    [ValidateSet('HSO', 'Minimal')]
    [string]$Profile,                                     # HSO = full defaults incl. HSO overrides
    [switch]$NoBackup
)
$ErrorActionPreference = 'Stop'
$targetName = 'd365fo-dev-standards'
$target     = Join-Path $SkillsRoot $targetName

# ---------- 1. resolve & unpack source ----------
$srcDir = $null
if ($SourceDir) {
    $srcDir = $SourceDir
}
elseif ($ZipPath) {
    if (-not (Test-Path $ZipPath)) { throw "Zip not found: $ZipPath" }
    $tmp = Join-Path $env:TEMP "d365fo-init_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
    New-Item -ItemType Directory -Path $tmp | Out-Null
    Expand-Archive -Path $ZipPath -DestinationPath $tmp
    # package may be flat or wrapped in one folder - find the one holding SKILL.md
    $hit = Get-ChildItem $tmp -Recurse -Filter 'SKILL.md' | Select-Object -First 1
    if (-not $hit) { throw "SKILL.md not found inside the zip." }
    $srcDir = $hit.DirectoryName
}
else { throw "Provide -ZipPath or -SourceDir." }

# ---------- 2. backup existing, then install ----------
if (Test-Path $target) {
    $backup = "$target.backup_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
    if (-not $NoBackup) {
        Copy-Item $target $backup -Recurse
        Write-Host "Backed up existing skill -> $backup" -ForegroundColor Yellow
    }
}
New-Item -ItemType Directory -Path $SkillsRoot -Force | Out-Null
# robocopy /MIR mirrors source exactly (also removes stale files) without shell Remove-Item
# hooks; exit codes 0-7 are success
$null = robocopy $srcDir $target /MIR /NFL /NDL /NJH /NJS
if ($LASTEXITCODE -ge 8) { throw "robocopy failed with exit code $LASTEXITCODE" }
Write-Host "Installed -> $target" -ForegroundColor Green

# ---------- 3. confirm with user: model & standards profile ----------
if (-not $Model) {
    $Model = Read-Host 'Project model name (e.g. HSO / THK_BBG)'
}
if (-not $Prefix) {
    $defaultPrefix = ($Model -split '_')[0]
    if ($PSBoundParameters.ContainsKey('Model')) {
        $Prefix = $defaultPrefix      # agent-driven mode: derive silently
    }
    else {
        $answer = Read-Host "Object prefix (press Enter for '$defaultPrefix')"
        $Prefix = if ($answer) { $answer } else { $defaultPrefix }
    }
}
if (-not $Profile) {
    Write-Host ''
    Write-Host 'Use HSO default code standards?'
    Write-Host '  Y = HSO profile : full FTECH03 + HSO project overrides'
    Write-Host '                    (IgnoreEDTRelation convention, BON integration patterns,'
    Write-Host '                     THK_BBG specimen references, label pair en-US/zh-Hant)'
    Write-Host '  N = Minimal     : generic FTECH03 rules only, skip rules marked'
    Write-Host '                    "HSO project overrides"'
    do { $answer = Read-Host 'Y/N' } while ($answer -notmatch '^[YNyn]$')
    $Profile = if ($answer -match '^[Yy]$') { 'HSO' } else { 'Minimal' }
}

# ---------- 4. write config into SKILL.md ----------
$skillMdPath = Join-Path $target 'SKILL.md'
$skillMd     = Get-Content $skillMdPath -Raw -Encoding UTF8

# strip a previously generated section (never eat frontmatter: stop at name:/description:/--- too)
$skillMd = [regex]::Replace($skillMd, '(?ms)^## 项目配置（初始化生成，勿手改）.*?(?=^## |^# |^name:|^description:|^---|\z)', '')
$now     = Get-Date -Format 'yyyy-MM-dd HH:mm'
# single-quoted here-string + -f : prevents PowerShell escape sequences from eating chars
$section = @'

## 项目配置（初始化生成，勿手改）
- **Model**: {0}
- **对象前缀**: {1}
- **代码规范档位**: {2}
- **初始化时间**: {3}
- 档位含义：HSO = 完整规范 + 全部"HSO 项目覆盖项"（fields-and-edt.md 的 IgnoreEDTRelation 惯例、BON 集成模式、THK_BBG 标本引用、标签 en-US/zh-Hant 成对）；
  Minimal = 仅通用 FTECH03 规范，跳过所有标注"HSO 项目覆盖项"的规则；模板仍按 assets/ 选用，但示例中的 HSO/THK 标本引用只作参考。
'@ -f $Model, $Prefix, $Profile, $now

# insert immediately BEFORE the first H1 heading (always outside YAML frontmatter);
# if no H1 exists, append at end
$lines = $skillMd -split "(`r?`n)"
$h1Index = -1
for ($i = 0; $i -lt $lines.Count; $i += 2) {          # even indexes = text lines (odd = newline captures)
    if ($lines[$i] -match '^# ') { $h1Index = $i; break }
}
if ($h1Index -ge 0) {
    $before = $lines[0..($h1Index - 1)] -join ''
    $after  = $lines[$h1Index..($lines.Count - 1)] -join ''
    $skillMd = $before + $section + "`n`n" + $after
}
else {
    $skillMd = $skillMd.TrimEnd() + "`n" + $section + "`n"
}
[System.IO.File]::WriteAllText($skillMdPath, $skillMd, (New-Object System.Text.UTF8Encoding($true)))

Write-Host ''
Write-Host 'Project configuration written into SKILL.md:' -ForegroundColor Green
Write-Host "  Model   : $Model"
Write-Host "  Prefix  : $Prefix"
Write-Host "  Profile : $Profile"
Write-Host ''
Write-Host 'Done. In CodeBuddy the agent now loads these standards when the task matches'
Write-Host '(e.g. "新建表" / "接到需求" -> SKILL.md 任务路由索引).'
Write-Host ''
Write-Host 'Next: run .\Verify-DevEnvironment.ps1 to confirm environment readiness' -ForegroundColor Cyan
Write-Host '(sqlcmd / DYNAMICSXREFDB / PackagesLocalDirectory are NOT covered by this install).'
