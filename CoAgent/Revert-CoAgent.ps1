#requires -Version 7
<#
.SYNOPSIS  Restore the repo (toolkit tooling only, or everything with -Full) to the baseline: a git tag the user sets (default 'toolkit-baseline').
.DESCRIPTION
  Self-contained on purpose: it does not load anything from CoAgent\lib, so it still runs when the tooling
  was damaged during testing. Without -Yes it only previews. Needs git.
  Manual fallback if even this file is damaged:
    git checkout toolkit-baseline -- CoAgent docs/coagent
#>
[CmdletBinding()]
param([switch]$Full, [switch]$Yes)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent

# Settings come from sources.json; built-in defaults are used if it is missing or broken.
$tag = 'toolkit-baseline'
$paths = @('CoAgent/lib', 'CoAgent/Invoke-CoAgent.ps1', 'CoAgent/Revert-CoAgent.ps1', 'CoAgent/sources.json', 'CoAgent/toolcatalog.json', 'CoAgent/skills', 'docs/coagent')
try {
    $cfg = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'sources.json') -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
    if ($cfg.baselineTag) { $tag = $cfg.baselineTag }
    if ($cfg.toolkitPaths) { $paths = @($cfg.toolkitPaths) }
} catch { Write-Warning "sources.json unreadable ($($_.Exception.Message.Split("`n")[0])); using built-in defaults." }

# stderr lines (for example CRLF warnings) are dropped from the result; on failure they become the error text
function Invoke-Git { param([string[]]$GitArgs) $o = & git -C $root @GitArgs 2>&1; if ($LASTEXITCODE -ne 0) { throw "git $($GitArgs -join ' ') failed: $o" }; @($o | Where-Object { $_ -is [string] -and $_ }) }

& git -C $root rev-parse --verify --quiet "refs/tags/$tag" *> $null
if ($LASTEXITCODE -ne 0) { throw "Baseline tag '$tag' not found. Create it on a clean toolkit commit: git tag $tag <commit>" }
$scope = if ($Full) { @('.') } else { $paths }

$actions = New-Object System.Collections.Generic.List[object]
# tracked files that differ from the baseline (working tree vs tag), no rename detection
foreach ($line in @(Invoke-Git (@('diff', '--no-renames', '--name-status', $tag, '--') + $scope))) {
    if ($line -notmatch "^[ADMTU]`t") { continue }
    $st, $f = $line -split "`t", 2
    if ($st -eq 'A') { $actions.Add(@{ op = 'delete'; path = $f; why = 'added since baseline' }) }
    else { $actions.Add(@{ op = 'restore'; path = $f; why = $(if ($st -eq 'D') { 'deleted since baseline' } else { 'modified since baseline' }) }) }
}
# untracked (not ignored) files
foreach ($f in @(Invoke-Git (@('-c', 'core.quotepath=off', 'ls-files', '-o', '--exclude-standard', '--') + $scope))) { if ($f) { $actions.Add(@{ op = 'delete'; path = $f.Trim('"'); why = 'untracked' }) } }
# ignored build/user files under Source, full mode only
if ($Full) { foreach ($f in @(Invoke-Git @('-c', 'core.quotepath=off', 'ls-files', '-o', '-i', '--exclude-standard', '--', 'Source'))) { if ($f) { $actions.Add(@{ op = 'delete'; path = $f.Trim('"'); why = 'ignored file under Source' }) } } }

$mode = if ($Full) { 'FULL reset (project files too)' } else { 'tooling only' }
"Revert mode: $mode, baseline tag '$tag'"
if (-not $actions.Count) { 'Nothing to revert: already matches the baseline.'; return }
foreach ($a in $actions) { "  {0,-8} {1}   ({2})" -f $a.op.ToUpper(), $a.path, $a.why }
$del = @($actions | Where-Object { $_.op -eq 'delete' }).Count
"$($actions.Count - $del) file(s) to restore, $del file(s) to delete."
if (-not $Yes) { 'Preview only. Re-run with -Yes to apply.'; return }

foreach ($a in $actions) {
    $abs = Join-Path $root $a.path
    if ($a.op -eq 'restore') { Invoke-Git @('checkout', $tag, '--', $a.path) | Out-Null }
    else {
        & git -C $root rm -f -q --cached --ignore-unmatch -- $a.path *> $null
        if (Test-Path -LiteralPath $abs) { Remove-Item -LiteralPath $abs -Force }
    }
}
# remove directories left empty (never .git)
Get-ChildItem $root -Recurse -Directory -Force | Where-Object { $_.FullName -notmatch '\\\.git(\\|$)' } |
    Sort-Object { $_.FullName.Length } -Descending | Where-Object { -not (Get-ChildItem $_.FullName -Force) } | Remove-Item -Force
"Reverted ($mode)."
if (-not $Full) { 'Linked host files were not touched. Run Invoke-CoAgent.ps1 -Action Link -AgentHost <claude|copilot> if the tooling changes affect them.' }
