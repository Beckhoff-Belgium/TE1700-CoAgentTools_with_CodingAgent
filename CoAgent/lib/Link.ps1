# Link: wire imported originals into the host agent started at the repo root. Wiring only - bodies stay verbatim.
# Files this script writes are recorded in generated\links.json; it only overwrites files it created itself
# (or identical content), otherwise the file is skipped and reported unless -Force.

$script:RepoRoot = Split-Path $script:ToolkitRoot -Parent
$script:LinksFile = { Join-Path $script:ToolkitRoot 'generated\links.json' }
$script:Warnings = New-Object System.Collections.Generic.List[string]

function Get-Links { $l = Read-Json (& $script:LinksFile); if (-not $l) { $l = @{ files = @{} } }; $l }

function Write-Linked([string]$rel, [string]$text, $links, [switch]$Force, [switch]$WhatIf) {
    $abs = Join-Path $script:RepoRoot $rel
    if (Test-Path -LiteralPath $abs) {
        $cur = Get-Content -LiteralPath $abs -Raw -Encoding UTF8
        if ($cur -eq $text) { return }
        if (-not $links.files.ContainsKey($rel) -and -not $Force) { $script:Warnings.Add("SKIPPED (exists, not created by toolkit): $rel"); return }
    }
    if ($WhatIf) { "would write: $rel"; return }
    New-Item -ItemType Directory -Force (Split-Path $abs -Parent) | Out-Null
    $text | Set-Content -LiteralPath $abs -Encoding UTF8 -NoNewline
    $links.files[$rel] = (Get-Date -Format s)
    "wrote: $rel"
}

function Copy-Linked([string]$srcAbs, [string]$rel, $links, [switch]$Force, [switch]$WhatIf) {
    Write-Linked $rel (Get-Content -LiteralPath $srcAbs -Raw -Encoding UTF8) $links -Force:$Force -WhatIf:$WhatIf
}

function Set-ManagedBlock([string]$rel, [string]$block, $links, [switch]$WhatIf) {
    $abs = Join-Path $script:RepoRoot $rel
    $b = '<!-- coagent:begin -->'; $e = '<!-- coagent:end -->'
    $wrapped = "$b`n$block`n$e"
    $cur = if (Test-Path $abs) { Get-Content $abs -Raw -Encoding UTF8 } else { '' }
    $new = if ($cur -match [regex]::Escape($b)) { [regex]::Replace($cur, "(?s)$([regex]::Escape($b)).*?$([regex]::Escape($e))", { $wrapped }) }
           elseif ($cur) { $cur.TrimEnd() + "`n`n" + $wrapped + "`n" } else { $wrapped + "`n" }
    if ($new -eq $cur) { return }
    if ($WhatIf) { "would update managed block in: $rel"; return }
    $new | Set-Content $abs -Encoding UTF8 -NoNewline; $links.files[$rel] = 'managed-block'; "updated block: $rel"
}

function Get-OriginalPath([string]$dest) { Join-Path $script:ToolkitRoot "originals\$dest" }

function Get-AgentDescription($fm) {
    $d = $fm.meta['description']; $u = $fm.meta['usage']
    if ($u) { (($u -split '\r?\n' | ForEach-Object { $_.Trim() }) -join ' ') } elseif ($d) { $d } else { $fm.meta['name'] }
}

$script:BootstrapText = @'
## TwinCAT CoAgent toolkit

This repo links the TE1700 TwinCAT CoAgent tools (agents, skills, MCP servers) to the coding agent started at the repo root. Toolkit and rules: `CoAgent/` and `docs/coagent/toolkit-overview.md`.

- Syncing with the installed CoAgent tools is an explicit command that only the user can start by typing `/kit-sync` (the skill is hidden from the agent's Skill tool). Never sync, update or import on your own.
- Host wiring is not stored in this repo: the folders of the coding agent (`.claude/`, `.github/`) are created on demand. If the skills `kit-sync` etc. are missing in the folder of the agent you are (`.claude/skills/` for Claude Code, `.github/skills/` for GitHub Copilot), run `pwsh CoAgent/Invoke-CoAgent.ps1 -Action Bootstrap -AgentHost claude` (or `copilot`). It links only the toolkit's own skills and imports no CoAgent content. Then ask the user to restart the session.
- Only exception: if `CoAgent/manifest.json` is missing or has no items AND `CoAgent/selection.json` does not contain `"firstRunPrompted": true`, ask the user ONCE whether to sync now, then run `pwsh CoAgent/Invoke-CoAgent.ps1 -Action MarkPrompted`. If they say yes, tell them to type `/kit-sync`, or read `CoAgent/skills/kit-sync/SKILL.md` and follow its steps (do not try to invoke it with the Skill tool). If they say no, do not ask again.
- Treat files under `CoAgent/originals/` as read-only vendor copies; change toolkit code instead.
- Three more explicit commands (never run them on your own): the `kit-reset` skill removes everything a sync produced and returns the toolkit to the empty, never synced state (the tooling stays); the `kit-revert` skill restores the toolkit tooling (or, with `-Full`, the whole repo) to the point in the git timeline the user marked as baseline with a git tag (default `toolkit-baseline`); the `kit-import-project` skill copies the project-specific files of an existing project into this repo. All three preview first and need the user's confirmation before applying.
'@

# Toolkit-authored (NOT part of the CoAgent original). Adapts the orchestrator text to a host agent that has its own tools.
$script:HostAdaptation = @'
### Host adaptation (added by the toolkit, not part of the CoAgent original)

The orchestrator text above was written for CoAgent, where the orchestrator has no tools of its own. You are the host coding agent and keep your own tools (file editing, shell, search). The CoAgent tools take priority:

- For anything the CoAgent agents or MCP tools cover, use them instead of your own tools or your memory: the TwinCAT project and PLC code through the `coagent-plc-*` agents and the `TcCoAgentWorkbench` MCP tools, Beckhoff library and product facts through `coagent-plc-docs-researcher-agent` (the "documentation agent" above; it uses the `infosys-search` MCP server), HMI work through the `tchmi*` agents.
- Use your own tools for everything CoAgent does not cover, and for work that is not TwinCAT specific (for example scripts and repo maintenance).
- Do not edit TwinCAT project files directly with your own file tools when a CoAgent tool can make the change.
- The delegation rules above (one delegate per domain, never two writers on the same project, put everything the delegate needs into the task, check the report) still apply.
- The `tc-rag-server` MCP server is described by the imported `coagent-twincat-rag-server` agent (a retrieval helper for the PLC agent). It may expose no tools on this machine; do not rely on it unless its tools are actually listed.
'@

function Invoke-Link([ValidateSet('claude', 'copilot', 'generic')][string]$AgentHost, [switch]$Force, [switch]$WhatIf) {
    $man = Get-Manifest; $links = Get-Links; $out = @()
    $imported = @($man.items.Keys | ForEach-Object { $man.items[$_] + @{ id = $_ } })
    $skillSrc = Join-Path $script:ToolkitRoot 'skills\kit-sync\SKILL.md'

    # Toolkit's own explicit-sync skill (always)
    $skillDirs = @{ claude = '.claude\skills'; copilot = '.github\skills'; generic = '' }
    if ($AgentHost -ne 'generic') {
        foreach ($sd in Get-ChildItem (Join-Path $script:ToolkitRoot 'skills') -Directory) {
            $out += Copy-Linked (Join-Path $sd.FullName 'SKILL.md') "$($skillDirs[$AgentHost])\$($sd.Name)\SKILL.md" $links -Force:$Force -WhatIf:$WhatIf
        }
    }

    $orch = ''; $index = @()
    foreach ($it in ($imported | Sort-Object { $_.dest })) {
        $abs = Get-OriginalPath $it.dest
        switch ($it.kind) {
            'orchestrator' { $orch = (Read-Frontmatter $abs).body.Trim() }
            { $_ -in 'agent', 'guidance' } {
                $fm = Read-Frontmatter $abs
                $slug = Get-Slug $(if ($fm.meta['name']) { $fm.meta['name'] } else { [IO.Path]::GetFileNameWithoutExtension($abs) })
                $name = if ($slug -like 'coagent-*') { $slug } else { "coagent-$slug" }
                if ($it.kind -eq 'guidance' -and (Get-ToolList $fm.meta['tools']).Count -eq 0) { $script:Warnings.Add("$name : original has tools: [] (no tools of its own); the host agent will inherit all tools - review") }
                $desc = (Get-AgentDescription $fm).Replace('"', "'")
                $index += "- ``$name``: $desc (original: ``CoAgent/originals/$($it.dest -replace '\\','/')``)"
                if ($AgentHost -eq 'claude') {
                    $tl = Get-ToolList $fm.meta['tools']; $map = ConvertTo-ClaudeTools $tl
                    if ($map.unmapped) { $script:Warnings.Add("$name : no Claude equivalent for: $($map.unmapped -join ', ') (dropped)") }
                    $front = "---`nname: $name`ndescription: `"$desc`"`n" + $(if ($map.mapped) { "tools: $($map.mapped -join ', ')`n" }) + '---'
                    if ($tl -and -not $map.mapped) { $script:Warnings.Add("$name : no tool could be mapped; tools key omitted, so it inherits ALL tools - review") }
                    $out += Write-Linked ".claude\agents\$name.md" "$front`n$($fm.body)" $links -Force:$Force -WhatIf:$WhatIf
                } elseif ($AgentHost -eq 'copilot') {
                    $front = "---`nname: $name`ndescription: `"$desc`"`n---"
                    $out += Write-Linked ".github\agents\$name.agent.md" "$front`n$($fm.body)" $links -Force:$Force -WhatIf:$WhatIf
                }
            }
            'skill' {
                $n = (Read-Frontmatter $abs).meta['name']; if (-not $n) { $n = Split-Path (Split-Path $abs -Parent) -Leaf }
                $index += "- skill ``$n`` (original: ``CoAgent/originals/$($it.dest -replace '\\','/')``)"
                if ($AgentHost -ne 'generic') { $out += Copy-Linked $abs "$($skillDirs[$AgentHost])\$n\SKILL.md" $links -Force:$Force -WhatIf:$WhatIf }
            }
            'hmi-host' {   # vendor-made host renderings, copied verbatim
                if ($AgentHost -eq 'claude' -and $it.dest -like 'hmi\host-agents\claude\*') { $out += Copy-Linked $abs ".claude\agents\$(Split-Path $it.dest -Leaf)" $links -Force:$Force -WhatIf:$WhatIf }
                if ($AgentHost -eq 'copilot' -and $it.dest -like 'hmi\host-agents\copilot\*') { $out += Copy-Linked $abs ".github\agents\$(Split-Path $it.dest -Leaf)" $links -Force:$Force -WhatIf:$WhatIf }
            }
            'hmi-host-skill' {
                if ($AgentHost -eq 'copilot') { $n = Split-Path (Split-Path $abs -Parent) -Leaf; $out += Copy-Linked $abs ".github\skills\$n\SKILL.md" $links -Force:$Force -WhatIf:$WhatIf }
            }
            'hmi-agent' { $index += "- HMI agent doc ``CoAgent/originals/$($it.dest -replace '\\','/')`` (neutral original)" }
        }
    }

    # MCP servers
    $servers = [ordered]@{}
    foreach ($it in ($imported | Where-Object kind -eq 'mcp-server')) {
        $d = Read-Json (Get-OriginalPath $it.dest)
        $cmd = (Expand-Env $d.command.Replace('%DETECT%', $d.detect)); $args2 = @($d.args | ForEach-Object { Expand-Env ([string]$_).Replace('%DETECT%', $d.detect) })
        $servers[$d.name] = [ordered]@{ type = 'stdio'; command = $cmd; args = $args2 }
        if ($d.env -and $d.env.Count) {
            $envOut = [ordered]@{}; foreach ($ek in $d.env.Keys) { $envOut[$ek] = (Expand-Env ([string]$d.env[$ek])) }
            $servers[$d.name]['env'] = $envOut
        }
        if ($d.status -notlike 'verified*' -and $d.status -ne 'vendor-config') { $script:Warnings.Add("MCP '$($d.name)': launch command is unverified - $($d.note)") }
    }
    if ($servers.Count) {
        # Copilot CLI and Claude Code both read workspace .mcp.json with 'mcpServers'; Copilot CLI ignores .vscode\mcp.json
        $rel = '.mcp.json'
        $key = 'mcpServers'
        if ($AgentHost -ne 'generic') {
            $abs = Join-Path $script:RepoRoot $rel
            $cur = if (Test-Path $abs) { Read-Json $abs } else { @{} }
            if (-not $cur.ContainsKey($key)) { $cur[$key] = @{} }
            foreach ($k in $servers.Keys) { $cur[$key][$k] = $servers[$k] }
            # Servers defined in sources.json are toolkit-owned: drop the ones that are no longer imported (deselected)
            foreach ($own in @((Get-Sources).mcpServers.Keys)) { if ($own -notin $servers.Keys -and $cur[$key].ContainsKey($own)) { $cur[$key].Remove($own); $out += "removed MCP server '$own' from $rel (not imported)" } }
            $json = $cur | ConvertTo-Json -Depth 10
            if ($WhatIf) { $out += "would write: $rel" } else { New-Item -ItemType Directory -Force (Split-Path $abs -Parent) | Out-Null; $json | Set-Content $abs -Encoding UTF8; $links.files[$rel] = 'merged'; $out += "wrote: $rel" }
        }
    }

    # Root instructions (agent-neutral AGENTS.md; CLAUDE.md just imports it)
    $block = $script:BootstrapText
    if ($orch) { $block += "`n`n## Orchestrator (from CoAgent original)`n`n$orch`n`n$($script:HostAdaptation)" }
    if ($index) { $block += "`n`n## Imported CoAgent assets`n`n" + ($index -join "`n") }
    $out += Set-ManagedBlock 'AGENTS.md' $block $links -WhatIf:$WhatIf
    if ($AgentHost -eq 'claude') { $out += Write-Linked 'CLAUDE.md' "@AGENTS.md`n" $links -Force:$Force -WhatIf:$WhatIf }

    if (-not $WhatIf) { Write-Json $links (& $script:LinksFile) }
    $out | Where-Object { $_ }
    foreach ($w in $script:Warnings) { "WARNING: $w" }
}

function Invoke-Bootstrap([ValidateSet('claude', 'copilot', 'generic', 'none')][string]$AgentHost = 'claude', [switch]$WhatIf) {
    # Links only the toolkit's own assets for ONE host (its skills) plus the root rules. No CoAgent content is imported.
    # 'generic' and 'none' write no host folders (.claude / .github); the host recreates them by running this action.
    $links = Get-Links; $out = @()
    $skillSrc = Join-Path $script:ToolkitRoot 'skills\kit-sync\SKILL.md'
    $skillRoot = @{ claude = '.claude\skills'; copilot = '.github\skills' }[$AgentHost]
    if ($skillRoot) { foreach ($sd in Get-ChildItem (Join-Path $script:ToolkitRoot 'skills') -Directory) {
        $out += Copy-Linked (Join-Path $sd.FullName 'SKILL.md') "$skillRoot\$($sd.Name)\SKILL.md" $links -WhatIf:$WhatIf
    } }
    $out += Set-ManagedBlock 'AGENTS.md' $script:BootstrapText $links -WhatIf:$WhatIf
    $out += Write-Linked 'CLAUDE.md' "@AGENTS.md`n" $links -WhatIf:$WhatIf
    if (-not $WhatIf) { Write-Json $links (& $script:LinksFile) }
    $out | Where-Object { $_ }; foreach ($w in $script:Warnings) { "WARNING: $w" }
}
