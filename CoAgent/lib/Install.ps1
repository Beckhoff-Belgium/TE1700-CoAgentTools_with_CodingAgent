# Install: copy the toolkit from a clone of the kit repo into another repo (-Target, default: current folder).
# Copies the toolkit tooling (toolkitPaths in sources.json), never the kit's own README.md, LICENSE or any synced state.
# A target without code or docs of its own also gets the Source\ and docs\ skeleton.
# The target gets a 0BSD LICENSE and a README.md only when it has none.

$script:ZeroBsdText = @'
BSD Zero Clause License

Copyright (C) {0} by <copyright holder>

Permission to use, copy, modify, and/or distribute this software for any
purpose with or without fee is hereby granted.

THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH
REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY
AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT,
INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM
LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR
OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR
PERFORMANCE OF THIS SOFTWARE.
'@

$script:InstallReadmeText = @'
# {0}

This repository uses the Beckhoff TE1700 CoAgent coding-agent toolkit for TwinCAT 3.

## What the kit import did

- Added `CoAgent\` (toolkit scripts, skills and toolkit documentation in `CoAgent\docs\`). The kit's own README and LICENSE were not copied.
- {1}
- Added or updated the `AGENTS.md` rules block and `CLAUDE.md`.
- Linked the kit's own skills for your coding agent (`.claude\skills\` or `.github\skills\`).
- Added a 0BSD `LICENSE` if the repo had none, and this README if the repo had none.
- No CoAgent agents, skills or MCP servers were imported yet: the kit starts from a clean sheet on every machine.

## Repository structure

```text
{2}
```

## Next steps

1. Restart the coding agent session so it sees the kit skills.
2. Type `/kit-sync` yourself in the agent prompt to import the CoAgent tools installed on this machine (TwinCAT CoAgent must be installed).
3. Put your TwinCAT solution in `Source\` (or keep your existing layout).
4. Replace `<copyright holder>` in `LICENSE`, or replace the license altogether.
5. Replace this README with a description of your project.

Toolkit documentation: `CoAgent\docs\toolkit-overview.md`.
'@

# Code or docs of its own: any folder other than dot-folders and CoAgent\, or a solution/project file at the root
function Test-HasStructure([string]$root) {
    [bool](@(Get-ChildItem -LiteralPath $root -Directory | Where-Object { $_.Name -notlike '.*' -and $_.Name -ne 'CoAgent' }).Count -or
        @(Get-ChildItem -LiteralPath $root -File | Where-Object { $_.Extension -in '.sln', '.tsproj', '.tspproj', '.plcproj', '.hmiproj' }).Count)
}

function Get-RepoTree([string]$root) {
    $skip = '.git', '.vs', '.claude', '.github'
    foreach ($d in Get-ChildItem -LiteralPath $root -Directory -Force | Where-Object Name -notin $skip | Sort-Object Name) {
        "$($d.Name)\"
        Get-ChildItem -LiteralPath $d.FullName -Directory | Sort-Object Name | ForEach-Object { "  $($_.Name)\" }
    }
    Get-ChildItem -LiteralPath $root -File -Force | Sort-Object Name | ForEach-Object Name
    if (-not (Test-Path -LiteralPath (Join-Path $root 'README.md'))) { 'README.md' }
}

function Invoke-Install([string]$Target, [ValidateSet('claude', 'copilot', 'generic')][string]$AgentHost = 'claude', [switch]$WhatIf) {
    if (-not $Target) { $Target = (Get-Location).Path }
    if (-not (Test-Path -LiteralPath $Target)) { throw "Target folder not found: $Target" }
    $src = [IO.Path]::GetFullPath((Split-Path $script:ToolkitRoot -Parent)).TrimEnd('\')
    $dst = [IO.Path]::GetFullPath((Resolve-Path -LiteralPath $Target).Path).TrimEnd('\')
    if ($src -ieq $dst) { throw 'Target is the kit repo itself. Run Install with -Target <your project repo>.' }
    $out = @()
    $addSkeleton = -not (Test-HasStructure $dst)
    foreach ($rel in (Get-Sources).toolkitPaths) {
        $from = Join-Path $src $rel; $to = Join-Path $dst $rel
        if (-not (Test-Path -LiteralPath $from)) { continue }
        if ($WhatIf) { $out += "would copy: $rel"; continue }
        New-Item -ItemType Directory -Force (Split-Path $to -Parent) | Out-Null
        if (Test-Path -LiteralPath $from -PathType Container) { New-Item -ItemType Directory -Force $to | Out-Null; Copy-Item (Join-Path $from '*') $to -Recurse -Force }
        else { Copy-Item -LiteralPath $from $to -Force }
        $out += "copied: $rel"
    }
    $cfg = Join-Path $dst 'CoAgent'
    foreach ($f in @{ 'manifest.json' = '{ "items": {} }'; 'selection.json' = '{ "items": {}, "firstRunPrompted": false }' }.GetEnumerator()) {
        $p = Join-Path $cfg $f.Key
        if (-not $WhatIf -and -not (Test-Path -LiteralPath $p)) { Set-Content -LiteralPath $p -Value $f.Value -Encoding UTF8 }
    }
    $hasLicense = [bool](Get-ChildItem -LiteralPath $dst -File -Force | Where-Object { $_.BaseName -match '^(LICENSE|LICENCE|COPYING)$' })
    if ($hasLicense) { $out += 'kept: existing license' }
    elseif ($WhatIf) { $out += 'would write: LICENSE (0BSD)' }
    else { ($script:ZeroBsdText -f (Get-Date).Year) | Set-Content -LiteralPath (Join-Path $dst 'LICENSE') -Encoding UTF8; $out += 'wrote: LICENSE (0BSD, set the copyright holder)' }
    if ($addSkeleton) {
        foreach ($rel in 'Source\.gitignore', 'Source\README.md', 'docs\README.md') {
            if ($WhatIf) { $out += "would copy: $rel"; continue }
            New-Item -ItemType Directory -Force (Split-Path (Join-Path $dst $rel) -Parent) | Out-Null
            Copy-Item -LiteralPath (Join-Path $src $rel) (Join-Path $dst $rel)
            $out += "copied: $rel"
        }
    }
    else { $out += 'kept: existing folder structure (no Source\ or docs\ added)' }
    $out
    if (-not $WhatIf) {
        # Bootstrap runs from the installed copy so the links and AGENTS.md block belong to the target repo
        & pwsh -NoProfile -File (Join-Path $cfg 'Invoke-CoAgent.ps1') -Action Bootstrap -AgentHost $AgentHost
    }
    # Written last so the listed structure includes everything added above
    $readme = Join-Path $dst 'README.md'
    if (Test-Path -LiteralPath $readme) { 'kept: existing README.md' }
    elseif ($WhatIf) { 'would write: README.md' }
    else {
        $added = if ($addSkeleton) { 'Added a `Source\` folder for the TwinCAT solution (with its `.gitignore`) and a `docs\` folder for detailed project information.' }
                 else { 'Left your existing folder structure as it was.' }
        ($script:InstallReadmeText -f (Split-Path $dst -Leaf), $added, ((Get-RepoTree $dst) -join "`n")) | Set-Content -LiteralPath $readme -Encoding UTF8
        'wrote: README.md'
    }
}
