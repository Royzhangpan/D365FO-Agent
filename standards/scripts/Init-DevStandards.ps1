<#
.SYNOPSIS
  Initialize the d365fo-dev-standards skill into a project environment.
.DESCRIPTION
  1. Unpack (zip) or copy (dir) the skill package to <SkillsRoot>\d365fo-dev-standards
     (existing folder is backed up first).
  2. AFTER installation, collect three facts from the user (the agent must ASK, not guess):
       (a) Project name        - e.g. Bluebell; project-level knowledge is archived under
                                 knowledge\d365fo-coding-experience\projects\<ProjectName>\
       (b) Adopt HSO standards - Y = HSO profile (full FTECH03 + HSO company overrides)
                                 N = the user MUST supply their own standards document
                                      (path is validated and recorded; profile = External)
       (c) Use "HSO" as prefix - if not, the user must give the object prefix to use
     Model is also confirmed (defaults to the project name), since it selects the
     AOT model the code is written into.
  3. The answers are written into SKILL.md as a generated section so the agent follows
     them in every later session. Answers given via -ProjectName / -Model / -Prefix /
     -Profile / -StandardsDoc skip the interactive prompts (agent-driven mode).
.EXAMPLE
  .\Init-DevStandards.ps1 -ZipPath .\d365fo-dev-standards_20261202_1000.zip
  .\Init-DevStandards.ps1 -SourceDir ..\standards -ProjectName Bluebell -Model HSO -Prefix HSO -Profile HSO
  .\Init-DevStandards.ps1 -ProjectName Contoso -Model Contoso -Prefix CTS -Profile External -StandardsDoc D:\docs\coding-standard.md
#>
[CmdletBinding()]
param(
    [string]$ZipPath,
    [string]$SourceDir,                                   # alternative to -ZipPath
    [string]$SkillsRoot = "$env:USERPROFILE\.codebuddy\skills",
    [string]$ExperienceRoot = "$env:USERPROFILE\.codebuddy\knowledge\d365fo-coding-experience",
                                                          # scanned for already-recorded projects
    [string]$ProjectName,                                 # e.g. Bluebell -> projects/<ProjectName>/
    [string]$Model,                                       # AOT model, e.g. HSO / Contoso
    [string]$Prefix,                                      # object prefix, default: HSO
    [ValidateSet('HSO', 'Minimal', 'External')]
    [string]$Profile,                                     # HSO = HSO standards; External = user's own document; Minimal = generic FTECH03 only
    [string]$StandardsDoc,                                # required when Profile = External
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

# ---------- 3. collect project facts (ask the user, never guess) ----------
# agent-driven mode = facts were passed on the command line
$agentMode = $PSBoundParameters.ContainsKey('ProjectName') -or
             $PSBoundParameters.ContainsKey('Model') -or
             $PSBoundParameters.ContainsKey('Prefix') -or
             $PSBoundParameters.ContainsKey('Profile')

# 3.1 project name - always required; list recorded projects, allow a new one
$projectsRoot  = Join-Path $ExperienceRoot 'projects'
$knownProjects = @()
if (Test-Path -LiteralPath $projectsRoot) {
    $knownProjects = @(Get-ChildItem -LiteralPath $projectsRoot -Directory -ErrorAction SilentlyContinue |
                       Sort-Object Name | Select-Object -ExpandProperty Name)
}
if (-not $ProjectName) {
    Write-Host ''
    if ($knownProjects.Count -gt 0) {
        Write-Host 'Projects already recorded in the experience base:' -ForegroundColor Cyan
        for ($i = 0; $i -lt $knownProjects.Count; $i++) {
            Write-Host ('  {0}. {1}' -f ($i + 1), $knownProjects[$i])
        }
        Write-Host '  Enter a number to pick one, or type a NEW project name.' -ForegroundColor DarkGray
    }
    else {
        Write-Host 'No project recorded yet in the experience base - type a new project name.' -ForegroundColor DarkGray
    }
    do { $ProjectName = Read-Host 'Project name' }
    while (-not $ProjectName.Trim())

    $ProjectName = $ProjectName.Trim()
    $pick = 0
    if ([int]::TryParse($ProjectName, [ref]$pick) -and
        $pick -ge 1 -and $pick -le $knownProjects.Count) {
        $ProjectName = $knownProjects[$pick - 1]
    }
}
$ProjectName = $ProjectName.Trim()
if ($ProjectName -match '[\\/:*?"<>|]') { throw "Project name contains invalid path characters: $ProjectName" }
$projectState = if ($knownProjects -contains $ProjectName) {
    "existing -> projects\$ProjectName\"
} else {
    # new project: create its knowledge folders now so every later change item lands there
    foreach ($sub in @('basic', 'business')) {
        New-Item -ItemType Directory -Force -Path (Join-Path $projectsRoot (Join-Path $ProjectName $sub)) | Out-Null
    }
    "NEW -> projects\$ProjectName\ (basic/business created)"
}

# 3.2 adopt HSO standards?  N -> the user must supply their own standards document
if (-not $Profile) {
    Write-Host ''
    Write-Host 'Adopt the HSO code standards (FTECH03 + HSO company-level overrides)?'
    Write-Host '  Y = HSO      : full FTECH03 + HSO company overrides'
    Write-Host '  N = own doc  : you must provide your own standards document'
    do { $answer = Read-Host 'Y/N' } while ($answer -notmatch '^[YNyn]$')
    $Profile = if ($answer -match '^[Yy]$') { 'HSO' } else { 'External' }
}

if ($Profile -eq 'External') {
    if (-not $StandardsDoc) {
        Write-Host ''
        Write-Host 'Provide the path of YOUR standards document (md / docx / pdf / xlsx).' -ForegroundColor Yellow
        Write-Host 'Leave empty to fall back to Minimal (generic FTECH03 rules only).'
        $StandardsDoc = Read-Host 'Standards document path'
    }
    if (-not $StandardsDoc -or -not $StandardsDoc.Trim()) {
        $Profile     = 'Minimal'
        $StandardsDoc = ''
        Write-Host 'No document given -> profile downgraded to Minimal.' -ForegroundColor Yellow
    }
    else {
        $StandardsDoc = $StandardsDoc.Trim()
        if (-not (Test-Path -LiteralPath $StandardsDoc)) { throw "Standards document not found: $StandardsDoc" }
        if (-not (Test-Path -LiteralPath $StandardsDoc -PathType Leaf)) { throw "Standards document is not a file: $StandardsDoc" }
        $StandardsDoc = (Resolve-Path -LiteralPath $StandardsDoc).Path
    }
}

# 3.3 model name (AOT model the code is written into); defaults to the project name
if (-not $Model) {
    if ($agentMode) { $Model = $ProjectName }
    else {
        $answer = Read-Host "AOT model name (press Enter for '$ProjectName')"
        $Model  = if ($answer) { $answer.Trim() } else { $ProjectName }
    }
}

# 3.4 use "HSO" as the object prefix?  if not, the user tells the prefix
if (-not $Prefix) {
    if ($agentMode) { $Prefix = 'HSO' }
    else {
        Write-Host ''
        $answer = Read-Host 'Use "HSO" as the object prefix? (Y/N, Enter = Y)'
        if ($answer -match '^[Nn]$') {
            do { $Prefix = Read-Host 'Object prefix to use instead' } while (-not $Prefix.Trim())
            $Prefix = $Prefix.Trim()
        }
        else { $Prefix = 'HSO' }
    }
}
if ($Prefix -notmatch '^[A-Za-z][A-Za-z0-9_]*$') { throw "Prefix must start with a letter and contain only letters/digits/underscore: $Prefix" }

# ---------- 4. write config into SKILL.md ----------
$skillMdPath = Join-Path $target 'SKILL.md'
$skillMd     = Get-Content $skillMdPath -Raw -Encoding UTF8

# strip a previously generated section (never eat frontmatter: stop at name:/description:/--- too)
$skillMd = [regex]::Replace($skillMd, '(?ms)^## 项目配置（初始化生成，勿手改）.*?(?=^## |^# |^name:|^description:|^---|\z)', '')
$now     = Get-Date -Format 'yyyy-MM-dd HH:mm'
$docText = if ($StandardsDoc) { $StandardsDoc } else { '（无）' }
# single-quoted here-string + -f : prevents PowerShell escape sequences from eating chars
$section = @'

## 项目配置（初始化生成，勿手改）
- **项目名称**: {0}（项目级经验归档到 `knowledge\d365fo-coding-experience\projects\{0}\`）
- **Model**: {1}
- **对象前缀**: {2}
- **代码规范档位**: {3}
- **自有规范文档**: {4}
- **初始化时间**: {5}
- 名称概念区分：**项目名称** = 当前交付项目（如 Bluebell）；**Model** = 代码所属 AOT 模型；**对象前缀** = 新建对象名前缀；HSO 是公司简称，三者互不替代。
- 档位含义：HSO = 完整规范 + 全部"HSO 档位覆盖项"（fields-and-edt.md 的 IgnoreEDTRelation 惯例、THK_BBG 标本引用、标签 en-US/zh-Hant 成对）；HSO 是公司简称，档位为公司级规范，不含任何单一项目的框架细节。
  External = 以"自有规范文档"为准，本 skill 仅提供模板与工作流参考；与自有文档冲突时以自有文档为准。
  Minimal = 仅通用 FTECH03 规范，跳过所有标注"HSO 档位覆盖项"的规则；模板仍按 assets/ 选用，但示例中的 HSO/THK 标本引用只作参考。
'@ -f $ProjectName, $Model, $Prefix, $Profile, $docText, $now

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
Write-Host "  Project : $ProjectName  [$projectState]"
Write-Host "  Model   : $Model"
Write-Host "  Prefix  : $Prefix"
Write-Host "  Profile : $Profile"
Write-Host "  Doc     : $docText"
Write-Host ''
Write-Host 'Done. In CodeBuddy the agent now loads these standards when the task matches'
Write-Host '(e.g. "新建表" / "接到需求" -> SKILL.md 任务路由索引).'
Write-Host ''
Write-Host 'Next: run .\Verify-DevEnvironment.ps1 to confirm environment readiness' -ForegroundColor Cyan
Write-Host '(sqlcmd / DYNAMICSXREFDB / PackagesLocalDirectory are NOT covered by this install).'
