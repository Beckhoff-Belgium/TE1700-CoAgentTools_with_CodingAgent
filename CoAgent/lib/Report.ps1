# Report: Found / Missing in repo / Changed / Removed. Read-only except for writing reports\*.md.

function Get-Manifest {
    $m = Read-Json (Join-Path $script:ToolkitRoot 'manifest.json')
    if (-not $m) { $m = @{ items = @{} } }
    $m
}

function Get-LineDiff([string]$oldPath, [string]$newPath, [int]$max = 40) {
    $a = @(Get-Content -LiteralPath $oldPath -Encoding UTF8); $b = @(Get-Content -LiteralPath $newPath -Encoding UTF8)
    $d = Compare-Object $a $b | Select-Object -First $max
    $d | ForEach-Object { ($(if ($_.SideIndicator -eq '=>') { '+ ' } else { '- ' })) + $_.InputObject }
}

function Get-Versions {
    $s = Get-Sources; $v = [ordered]@{}
    $pj = Join-Path (Expand-Env $s.hmiRoot) 'package.json'
    if (Test-Path $pj) { $v['HMI MCP (package.json)'] = (Read-Json $pj).version }
    $addons = Expand-Env $s.addonsRoot; $fn = Expand-Env $s.functionsRoot
    foreach ($w in @(Get-ChildItem $addons, "$fn\python\dist" -Recurse -Filter *.whl -ErrorAction SilentlyContinue)) { $v[$w.Name] = 'wheel file' }
    $v
}

function Invoke-Report {
    $items = @(Find-CoAgentItems); $man = Get-Manifest
    $real = @($items | Where-Object kind -ne 'ref'); $refs = @($items | Where-Object kind -eq 'ref')
    $found = $real | Where-Object { $_.kind -ne 'mcp-server' -or $_.extra.found }
    $absent = $real | Where-Object { $_.kind -eq 'mcp-server' -and -not $_.extra.found }
    $sel = Get-Selection
    $deselected = @($found | Where-Object { $sel.items.ContainsKey($_.id) -and -not $sel.items[$_.id].import -and -not $man.items.ContainsKey($_.id) })
    $missing = @($found | Where-Object { -not $man.items.ContainsKey($_.id) -and ($deselected -notcontains $_) })
    $changed = @($found | Where-Object { $man.items.ContainsKey($_.id) -and $man.items[$_.id].sha256 -ne $_.sha256 })
    $removed = @($man.items.Keys | Where-Object { $id = $_; -not ($real | Where-Object id -eq $id) })

    $out = New-Object System.Collections.Generic.List[string]
    $out.Add("# CoAgent discovery report"); $out.Add("Generated $(Get-Date -Format s). Nothing was copied or changed.`n")
    $out.Add("## Versions seen"); foreach ($k in (Get-Versions).Keys) { $out.Add("- $k") }
    $out.Add("- TE1700 manual version 0.5.2 (public docs index page, 2026-11-19; not read from disk)`n")

    $out.Add("## 1. Found ($(@($found).Count))")
    foreach ($g in ($found | Group-Object kind | Sort-Object Name)) {
        $out.Add("`n### $($g.Name) ($($g.Count))")
        foreach ($i in $g.Group) { $out.Add("- ``$($i.name)`` -> originals\$($i.dest)" + $(if ($i.kind -eq 'mcp-server') { " [$($i.extra.status)]" })) }
    }
    if ($absent) { $out.Add("`n### MCP servers configured but not found on disk"); $absent | ForEach-Object { $out.Add("- $($_.name)") } }

    $out.Add("`n## 2. Missing in this repo ($($missing.Count))")
    if (-not $missing) { $out.Add('- none') } else { $missing | ForEach-Object { $out.Add("- [$($_.kind)] $($_.name)") } }

    $out.Add("`n### Deselected by you ($($deselected.Count)), not counted as missing")
    if ($deselected) { $deselected | ForEach-Object { $out.Add("- [$($_.kind)] $($_.name)") } } else { $out.Add('- none') }

    $out.Add("`n## 3. Changed in the official tools since last import ($($changed.Count))")
    if (-not $changed) { $out.Add('- none') }
    foreach ($c in $changed) {
        $out.Add("- [$($c.kind)] $($c.name)")
        $old = Join-Path $script:ToolkitRoot "originals\$($c.dest)"
        if ($c.source -and (Test-Path $old)) { $out.Add('  ```diff'); Get-LineDiff $old $c.source | ForEach-Object { $out.Add("  $_") }; $out.Add('  ```') }
    }
    if ($removed) { $out.Add("`n### In the manifest but no longer found at the source"); $removed | ForEach-Object { $out.Add("- $_") } }

    $out.Add("`n## Host renderings already installed on this machine (reference only, not imported)")
    $refs | ForEach-Object { $out.Add("- ``$($_.name)`` ($($_.tools.Count) tools)") }
    $unresolved = @($real | Where-Object { $_.kind -eq 'mcp-server' -and $_.extra.status -ne 'verified-from-package-json' })
    if ($unresolved) { $out.Add("`n## MCP launch commands you should verify"); $unresolved | ForEach-Object { $out.Add("- $($_.name): $($_.extra.definition.note)") } }

    $dir = Join-Path $script:ToolkitRoot 'reports'
    New-Item -ItemType Directory -Force $dir | Out-Null
    ($out -join "`n") | Set-Content (Join-Path $dir 'discovery.md') -Encoding UTF8
    $out
    return
}
