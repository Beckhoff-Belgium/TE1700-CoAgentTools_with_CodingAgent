# Read-only discovery of CoAgent assets. Returns a list of item objects.
# kinds: agent | orchestrator | skill | hmi-agent | hmi-host | hmi-host-skill | hmi-resource | mcp-server | ref

function New-Item2($kind, $id, $name, $dest, $src, $sha, $desc, $tools, $extra) {
    [pscustomobject]@{ id = $id; kind = $kind; name = $name; dest = $dest; source = $src; sha256 = $sha
        description = $desc; tools = @($tools); extra = $extra }
}

function Get-Sources { Read-Json (Join-Path $script:ToolkitRoot 'sources.json') }

function Find-CoAgentItems {
    $s = Get-Sources
    $items = New-Object System.Collections.Generic.List[object]
    $agentsRoot = Expand-Env $s.agentsRoot
    $hmiRoot = Expand-Env $s.hmiRoot

    if (Test-Path $agentsRoot) {
        Get-ChildItem $agentsRoot -Recurse -File -Filter *.md | ForEach-Object {
            $rel = $_.FullName.Substring($agentsRoot.Length).TrimStart('\')
            $fm = Read-Frontmatter $_.FullName
            if ($_.Name -eq 'SKILL.md') {
                $name = if ($fm.meta['name']) { $fm.meta['name'] } else { Split-Path $_.DirectoryName -Leaf }
                $kind = 'skill'
            } else {
                $name = if ($fm.meta['name']) { $fm.meta['name'] } else { $_.BaseName }
                $kind = if ($_.BaseName -eq 'orchestrator') { 'orchestrator' } else { 'agent' }
            }
            $items.Add((New-Item2 $kind "$kind`:agents\$rel" $name "agents\$rel" $_.FullName (Get-Sha $_.FullName) `
                $fm.meta['description'] (Get-ToolList $fm.meta['tools']) @{ domains = $fm.meta['domains'] }))
        }
    }

    if (Test-Path $hmiRoot) {
        $map = @(
            @{ sub = 'dist\agents'; filter = 'Agents.md'; kind = 'hmi-agent'; dest = 'hmi\agents' }
            @{ sub = 'dist\host-agents'; filter = '*.md'; kind = 'hmi-host'; dest = 'hmi\host-agents' }
            @{ sub = 'dist\host-skills'; filter = 'SKILL.md'; kind = 'hmi-host-skill'; dest = 'hmi\host-skills' }
        )
        foreach ($m in $map) {
            $root = Join-Path $hmiRoot $m.sub
            if (-not (Test-Path $root)) { continue }
            Get-ChildItem $root -Recurse -File -Filter $m.filter | ForEach-Object {
                $rel = $_.FullName.Substring($root.Length).TrimStart('\')
                $fm = Read-Frontmatter $_.FullName
                $items.Add((New-Item2 $m.kind "$($m.kind):$($m.dest)\$rel" $rel "$($m.dest)\$rel" $_.FullName (Get-Sha $_.FullName) `
                    $fm.meta['description'] (Get-ToolList $fm.meta['tools']) @{}))
            }
        }
        foreach ($f in 'registration.json', 'tools.json', 'control-catalog.json', 'extension-api.json') {
            $p = Join-Path $hmiRoot "resources\$f"
            if (Test-Path $p) { $items.Add((New-Item2 'hmi-resource' "hmi-resource:hmi\resources\$f" $f "hmi\resources\$f" $p (Get-Sha $p) '' @() @{})) }
        }
    }

    foreach ($name in $s.mcpServers.Keys) {
        $d = $s.mcpServers[$name]
        $found = Test-Path (Expand-Env $d.detect)
        # Not installed on this machine: not offered at all (the kit adapts to what is installed here)
        if (-not $found) { continue }
        $def = [ordered]@{ name = $name; command = $d.command; args = $d.args; detect = $d.detect; status = $d.status; note = $d.note }
        if ($d.env) { $def['env'] = $d.env }
        # Prefer the vendor's own mcp.json (launch command, args, env, cwd) over the fallback in sources.json
        if ($d.vendorConfig -and (Test-Path (Expand-Env $d.vendorConfig))) {
            $v = Read-Json (Expand-Env $d.vendorConfig)
            $entry = if ($v.ContainsKey('mcpServers') -and $v['mcpServers'].ContainsKey($d.vendorKey)) { $v['mcpServers'][$d.vendorKey] } elseif ($v.ContainsKey($d.vendorKey)) { $v[$d.vendorKey] } else { $null }
            if ($entry) {
                $def['command'] = $entry['command']; $def['args'] = $(if ($entry['args']) { @($entry['args']) } else { @() })
                if ($entry['env'] -and $entry['env'].Count) { $def['env'] = $entry['env'] } else { $def.Remove('env') }
                if ($entry['cwd']) { $def['cwd'] = $entry['cwd'] }
                $def['source'] = "vendor mcp.json ($($d.vendorKey))"
                if ($def['status'] -notlike 'verified*') { $def['status'] = 'vendor-config'; $def['note'] = "Launch command, args and env taken from the vendor's own mcp.json; not yet tested here." }
                $d = @{ detect = $d.detect; note = $d.note; status = $def['status'] }
            }
        }
        $json = $def | ConvertTo-Json -Depth 5
        $items.Add((New-Item2 'mcp-server' "mcp-server:mcp\$name.json" $name "mcp\$name.json" '' (Get-ShaOfText $json) $d.note @() `
            @{ found = $found; definition = $def; status = $d.status }))
    }

    # Vendor guidance (agents.md = agent definitions per MCP server) and vendor mcp.json files
    $gRoot = Expand-Env $s.guidanceRoot
    if (Test-Path $gRoot) {
        Get-ChildItem $gRoot -Recurse -File | Where-Object { $_.Name -in 'agents.md', 'mcp.json' } | ForEach-Object {
            $rel = $_.FullName.Substring($gRoot.Length).TrimStart('\')
            if (@($rel -split '\\' | Where-Object { $_ -in $s.guidanceExclude }).Count) { return }
            if ($_.Name -eq 'agents.md') {
                $fm = Read-Frontmatter $_.FullName
                $nm = if ($fm.meta['name']) { $fm.meta['name'] } else { $rel }
                $items.Add((New-Item2 'guidance' "guidance:guidance\$rel" $nm "guidance\$rel" $_.FullName (Get-Sha $_.FullName) `
                    $fm.meta['description'] (Get-ToolList $fm.meta['tools']) @{ folder = $rel }))
            } else {
                # Vendor mcp.json: not copied. Every server it defines that sources.json does not already cover becomes an
                # mcp-server item, so whatever is installed on the machine running the sync is offered (nothing machine-specific is kept in the repo).
                $v = Read-Json $_.FullName
                $defs = if ($v -and $v.ContainsKey('mcpServers')) { $v['mcpServers'] } else { $v }
                if ($defs) { foreach ($key in @($defs.Keys)) {
                    $e = $defs[$key]
                    if ($e -isnot [System.Collections.IDictionary] -or -not $e['command']) { continue }
                    if (@($s.mcpServers.Keys | Where-Object { $_ -eq $key -or $s.mcpServers[$_].vendorKey -eq $key }).Count) { continue }
                    $nm = if ($script:ServerAlias -and $script:ServerAlias.ContainsKey($key)) { $script:ServerAlias[$key] } else { $key }
                    $cmd = [string]$e['command']
                    $isPath = $cmd -match '[\\/]'
                    $fnd = if ($isPath) { Test-Path -LiteralPath $cmd } else { [bool](Get-Command $cmd -ErrorAction SilentlyContinue) }
                    if (-not $fnd) { continue }
                    $def = [ordered]@{ name = $nm; command = $cmd; args = $(if ($e['args']) { @($e['args']) } else { @() }); detect = $(if ($isPath) { $cmd } else { '' })
                        status = 'vendor-config'; note = "Auto-discovered from vendor mcp.json ($rel, key '$key'); not yet tested here."; source = "vendor mcp.json ($key)" }
                    if ($e['env'] -and $e['env'].Count) { $def['env'] = $e['env'] }
                    if ($e['cwd']) { $def['cwd'] = $e['cwd'] }
                    $items.Add((New-Item2 'mcp-server' "mcp-server:mcp\$nm.json" $nm "mcp\$nm.json" '' (Get-ShaOfText ($def | ConvertTo-Json -Depth 5)) $def.note @() `
                        @{ found = $fnd; definition = $def; status = 'vendor-config' }))
                } }
            }
        }
    }

    # Host renderings already installed on this machine (reference only, never imported)
    $refAgents = Expand-Env $s.referenceClaudeAgents
    if (Test-Path $refAgents) {
        Get-ChildItem $refAgents -Filter *.md | ForEach-Object {
            $fm = Read-Frontmatter $_.FullName
            $items.Add((New-Item2 'ref' "ref:claude-agent\$($_.Name)" $fm.meta['name'] "" $_.FullName (Get-Sha $_.FullName) `
                $fm.meta['description'] (Get-ToolList $fm.meta['tools']) @{}))
        }
    }
    $items
}
