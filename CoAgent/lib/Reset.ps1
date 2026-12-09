# Reset: bring the toolkit back to the empty (never synced) state. Previews unless -Yes.
# Removes everything a sync produced (originals\, manifest/selection entries, generated host files, MCP entries, report).
# Keeps the toolkit tooling (lib, scripts, sources.json, skills, docs), AGENTS.md and CLAUDE.md (the agent-neutral entry points).
# Nothing agent-specific stays: .claude\ and .github\ content is recreated by the agent itself (Bootstrap / Link).
# Project files (Source\, doc\, ...) are never touched.

function Invoke-Reset([switch]$Yes) {
    $links = Get-Links; $man = Get-Manifest; $s = Get-Sources
    $keep = @('AGENTS.md', 'CLAUDE.md')
    # server names the toolkit may have written into MCP config files
    $srvNames = @(@($s.mcpServers.Keys) + @($man.items.Values | Where-Object { $_.kind -eq 'mcp-server' } | ForEach-Object { [IO.Path]::GetFileNameWithoutExtension($_.dest) }) | Select-Object -Unique)

    $plan = New-Object System.Collections.Generic.List[object]
    foreach ($rel in @($links.files.Keys)) {
        if ($rel -in $keep) { continue }
        $abs = Join-Path $script:RepoRoot $rel
        if (-not ([IO.Path]::GetFullPath($abs)).StartsWith([IO.Path]::GetFullPath($script:RepoRoot))) { continue }
        if ($links.files[$rel] -eq 'merged') { $plan.Add(@{ op = 'mcp'; rel = $rel; abs = $abs }) }
        elseif (Test-Path -LiteralPath $abs) { $plan.Add(@{ op = 'delete'; rel = $rel; abs = $abs }) }
        else { $plan.Add(@{ op = 'forget'; rel = $rel; abs = $abs }) }   # file already gone: only drop the stale links.json entry
    }
    $orig = Join-Path $script:ToolkitRoot 'originals'
    $report = Join-Path $script:ToolkitRoot 'reports\discovery.md'
    $nOrig = if (Test-Path $orig) { @(Get-ChildItem $orig -Recurse -File -Force).Count } else { 0 }

    "Reset: back to the empty (never synced) toolkit state"
    foreach ($p in $plan) { if ($p.op -eq 'forget') { continue }; if ($p.op -eq 'delete') { "  DELETE   $($p.rel)" } else { "  MCP      remove toolkit servers from $($p.rel) ($($srvNames -join ', ')); file deleted if nothing else is left" } }
    "  DELETE   CoAgent\originals\ ($nOrig file(s))"
    if (Test-Path $report) { "  DELETE   CoAgent\reports\discovery.md" }
    "  CLEAR    CoAgent\manifest.json ($($man.items.Count) item(s)), CoAgent\selection.json (firstRunPrompted -> false), CoAgent\generated\links.json"
    "  REWRITE  AGENTS.md managed block (bootstrap rules only); the toolkit's own skills in .claude\ and .github\ are removed too"
    "  KEPT     toolkit tooling, docs, project files (Source\, doc\, ...), .claude\settings.local.json"
    if (-not $Yes) { 'Preview only. Re-run with -Yes to apply.'; return }

    foreach ($p in $plan) {
        if ($p.op -eq 'forget') { $links.files.Remove($p.rel); continue }
        if ($p.op -eq 'delete') {
            Remove-Item -LiteralPath $p.abs -Force; $links.files.Remove($p.rel)
            $dir = Split-Path $p.abs -Parent   # a skill folder left empty goes too (never agents\ or skills\ themselves)
            while ($dir.Length -gt $script:RepoRoot.Length -and -not (Get-ChildItem $dir -Force)) { Remove-Item -LiteralPath $dir -Force; $dir = Split-Path $dir -Parent }
            continue
        }
        if (Test-Path -LiteralPath $p.abs) {
            $j = Read-Json $p.abs
            foreach ($key in 'mcpServers', 'servers') {
                if ($j -and $j.ContainsKey($key)) { foreach ($n in $srvNames) { $j[$key].Remove($n) } }
            }
            $left = $j -and (@($j.Keys | Where-Object { -not ($_ -in 'mcpServers', 'servers' -and -not $j[$_].Count) }).Count)
            if ($left) { Write-Json $j $p.abs } else {
                Remove-Item -LiteralPath $p.abs -Force
                $dir = Split-Path $p.abs -Parent   # drop a folder (e.g. .vscode) the toolkit left empty
                while ($dir.Length -gt $script:RepoRoot.Length -and -not (Get-ChildItem $dir -Force)) { Remove-Item -LiteralPath $dir -Force; $dir = Split-Path $dir -Parent }
            }
        }
        $links.files.Remove($p.rel)
    }
    if (Test-Path $orig) { Get-ChildItem $orig -Force | Remove-Item -Recurse -Force }
    if (Test-Path $report) { Remove-Item -LiteralPath $report -Force }
    Write-Json @{ items = @{} } (Join-Path $script:ToolkitRoot 'manifest.json')
    Write-Json @{ firstRunPrompted = $false; items = @{} } (& $script:SelFile)
    Write-Json $links (& $script:LinksFile)
    Invoke-Bootstrap -AgentHost none   # rewrites the AGENTS.md block to the bootstrap text; links no host folder
    'Reset done. Restart the agent session. The agent recreates its own wiring: Invoke-CoAgent.ps1 -Action Bootstrap -AgentHost claude|copilot.'
}
