#requires -Version 7
<#
.SYNOPSIS  Agent-agnostic toolkit that finds the installed TE1700 TwinCAT CoAgent assets and links them to a host coding agent.
.DESCRIPTION
  Actions (run in this order; nothing is copied before you approve the selection):
    Install      copy the toolkit from a clone of the kit repo into another repo (-Target, default current folder); adds a 0BSD LICENSE and a README.md only when missing, then runs Bootstrap there
    Bootstrap    link only the toolkit's own skills for the chosen -AgentHost + root rules (no CoAgent content)
    Discover     read-only scan; prints the found list
    Report       Found / Missing in repo / Changed (+diff) -> reports\discovery.md
    Select       create/extend selection.json (edit "import" flags)
    Import       copy selected originals verbatim into originals\ and update manifest.json
    Link         generate host wiring (-AgentHost claude|copilot|generic)
    Status       one-line state, incl. whether the first-run question is still due
    MarkPrompted record that the one-time first-run question was asked
    Revert       restore the toolkit tooling (default) or, with -Full, the whole repo to the user's baseline (a git tag the user sets, default 'toolkit-baseline'); preview unless -Yes
    Reset        back to the empty (never synced) state: removes everything a sync produced, keeps the tooling; preview unless -Yes
    ImportProject copy the project-specific files of an existing project (-From <folder>) into this repo, never agent files; preview unless -Yes
  Use -WhatIf on Import/Link/Bootstrap to preview.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateSet('Install', 'Bootstrap', 'Discover', 'Report', 'Select', 'Import', 'Link', 'Status', 'MarkPrompted', 'Revert', 'Reset', 'ImportProject')][string]$Action,
    [ValidateSet('claude', 'copilot', 'generic')][string]$AgentHost = 'claude',
    [string]$From,
    [string]$Target,
    [switch]$Full,
    [switch]$Yes,
    [switch]$Force,
    [switch]$WhatIf
)
$ErrorActionPreference = 'Stop'
$script:ToolkitRoot = $PSScriptRoot
# Revert must work even when lib\ is damaged, so it is handled before anything is loaded.
if ($Action -eq 'Revert') { & (Join-Path $PSScriptRoot 'Revert-CoAgent.ps1') -Full:$Full -Yes:$Yes; return }
foreach ($f in 'Common', 'Discover', 'ToolMap', 'Report', 'Import', 'Link', 'Reset', 'ImportProject', 'Install') { . (Join-Path $PSScriptRoot "lib\$f.ps1") }

switch ($Action) {
    'Install' { Invoke-Install -Target $Target -AgentHost $AgentHost -WhatIf:$WhatIf }
    'Bootstrap' { Invoke-Bootstrap -AgentHost $AgentHost -WhatIf:$WhatIf }
    'Discover' { Find-CoAgentItems | Where-Object { $_.kind -ne 'ref' } | Sort-Object kind, name | Select-Object kind, name, @{n = 'found'; e = { if ($_.kind -eq 'mcp-server') { $_.extra.found } else { $true } } } | Format-Table -AutoSize }
    'Report' { Invoke-Report }
    'Select' { Invoke-Select }
    'Import' { Invoke-Import -WhatIf:$WhatIf }
    'Link' { Invoke-Link -AgentHost $AgentHost -Force:$Force -WhatIf:$WhatIf }
    'Status' {
        $m = Get-Manifest; $s = Get-Selection
        $empty = $m.items.Count -eq 0
        "imported items: $($m.items.Count); firstRunPrompted: $($s.firstRunPrompted); firstRunQuestionDue: $($empty -and -not $s.firstRunPrompted)"
    }
    'Reset' { Invoke-Reset -Yes:$Yes }
    'ImportProject' { Invoke-ImportProject -From $From -Yes:$Yes -Force:$Force }
    'MarkPrompted' { $s = Get-Selection; $s.firstRunPrompted = $true; Write-Json $s (& $script:SelFile); 'firstRunPrompted set.' }
}
