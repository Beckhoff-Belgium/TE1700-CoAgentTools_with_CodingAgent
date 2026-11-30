# Select + Import. Originals are copied byte-for-byte; MCP definitions are written from sources.json.

$script:SelFile = { Join-Path $script:ToolkitRoot 'selection.json' }

function Get-Selection {
    $s = Read-Json (& $script:SelFile)
    if (-not $s) { $s = @{ firstRunPrompted = $false; items = @{} } }
    $s
}

function Invoke-Select {
    $items = @(Find-CoAgentItems | Where-Object { $_.kind -ne 'ref' }); $sel = Get-Selection; $man = Get-Manifest
    $new = 0
    foreach ($i in $items) {
        if ($sel.items.ContainsKey($i.id)) { continue }
        $off = @((Get-Sources).defaultOff)
        $isOff = @($off | Where-Object { $i.name -like "*$_*" -or $i.dest -like "*$_*" }).Count -gt 0
        $default = if ($isOff) { $false } elseif ($i.kind -eq 'mcp-server') { [bool]$i.extra.found } else { $true }
        $sel.items[$i.id] = [ordered]@{ import = $default; kind = $i.kind; name = $i.name
            state = $(if ($man.items.ContainsKey($i.id)) { 'imported' } else { 'new' }) }
        $new++
    }
    Write-Json $sel (& $script:SelFile)
    "selection.json updated ($new new entries). Edit `"import`": true/false per item, then run -Action Import."
}

function Invoke-Import([switch]$WhatIf) {
    $sel = Get-Selection; $man = Get-Manifest
    if (-not $sel.items.Count) { throw 'No selection.json yet. Run -Action Select, review it, then Import.' }
    $items = @(Find-CoAgentItems | Where-Object { $_.kind -ne 'ref' })
    $n = 0
    foreach ($i in $items) {
        $c = $sel.items[$i.id]
        if (-not $c -or -not $c.import) { continue }
        if ($i.kind -eq 'mcp-server' -and -not $i.extra.found) { "skip (not installed): $($i.name)"; continue }
        if ($man.items.ContainsKey($i.id) -and $man.items[$i.id].sha256 -eq $i.sha256) { continue }
        $dst = Join-Path $script:ToolkitRoot "originals\$($i.dest)"
        if ($WhatIf) { "would import: originals\$($i.dest)"; $n++; continue }
        New-Item -ItemType Directory -Force (Split-Path $dst -Parent) | Out-Null
        if ($i.kind -eq 'mcp-server') { Write-Json $i.extra.definition $dst } else { Copy-Item -LiteralPath $i.source -Destination $dst -Force }
        $man.items[$i.id] = [ordered]@{ kind = $i.kind; dest = $i.dest; source = $i.source; sha256 = $i.sha256; importedAt = (Get-Date -Format s) }
        $c.state = 'imported'; $n++
    }
    # Items the user deselected after an earlier import are removed from the manifest and from originals\
    $removed = 0
    foreach ($id in @($man.items.Keys)) {
        $c = $sel.items[$id]
        if ($c -and -not $c.import) {
            $dst = Join-Path $script:ToolkitRoot "originals\$($man.items[$id].dest)"
            if ($WhatIf) { "would remove (deselected): originals\$($man.items[$id].dest)"; $removed++; continue }
            if (Test-Path -LiteralPath $dst) { Remove-Item -LiteralPath $dst -Force }
            $man.items.Remove($id); $c.state = 'deselected'; $removed++
        }
    }
    if ($removed) { "$removed deselected item(s) $(if ($WhatIf) { 'would be ' })removed." }
    if (-not $WhatIf) { Write-Json $man (Join-Path $script:ToolkitRoot 'manifest.json'); Write-Json $sel (& $script:SelFile) }
    "$n item(s) $(if ($WhatIf) { 'would be ' })imported."
}
