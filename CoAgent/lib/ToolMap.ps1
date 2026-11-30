# Tool-id mapping: CoAgent tool id -> host tool name. Never invents names:
#  * MCP tool names are accepted only if the same tool already appears in an agent file CoAgent installed for that host
#    (reference set read from ~\.claude\agents).
#  * 'builtin__' file tools use the small PROPOSED table below (semantic match, not vendor-documented) - review it.

$script:BuiltinToClaude = @{
    'builtin__read_text_file'   = 'Read'
    'builtin__write_text_file'  = 'Write'
    'builtin__edit_text_file'   = 'Edit'
    'builtin__replace_lines'    = 'Edit'
    'builtin__insert_text_file' = 'Edit'
    'builtin__list_directory'   = 'Glob'
    'builtin__grep'             = 'Grep'
}
# CoAgent MCP server prefix -> server name used in the generated host config (matches the names CoAgent's own Claude agents use)
$script:ServerAlias = @{ 'ba-filesearch-mcp' = 'infosys-search'; 'sysman-mcp' = 'TcCoAgentWorkbench'; 'twincat-ads' = 'TcCoAgentAds'
    'TcTestClientMCPServer' = 'TcTestClientMCPServer'; 'MTP-MCP-Server' = 'MTP-MCP-Server' }

function Get-ClaudeReferenceTools {
    $s = Get-Sources; $set = @{}
    # tools observed on the live servers (toolcatalog.json)
    $cat = Read-Json (Join-Path $script:ToolkitRoot 'toolcatalog.json')
    if ($cat) { foreach ($srv in $cat.Keys) { if ($srv -notlike '_*' -and $srv -ne 'observed') { foreach ($t in $cat[$srv]) { $set["mcp__${srv}__$t"] = $true } } } }
    $dir = Expand-Env $s.referenceClaudeAgents
    if (Test-Path $dir) {
        Get-ChildItem $dir -Filter *.md | ForEach-Object { Get-ToolList (Read-Frontmatter $_.FullName).meta['tools'] | ForEach-Object { $set[$_] = $true } }
    }
    $set
}

# Returns @{ mapped = string[]; unmapped = string[] }
function ConvertTo-ClaudeTools([string[]]$tools) {
    $ref = Get-ClaudeReferenceTools; $mapped = @(); $unmapped = @()
    foreach ($t in $tools) {
        $c = $null
        if ($script:BuiltinToClaude.ContainsKey($t)) { $c = $script:BuiltinToClaude[$t] }
        elseif ($t -match '^([^_]+(?:-[^_]+)*)__(.+)$' -and $script:ServerAlias.ContainsKey($Matches[1])) {
            $cand = "mcp__$($script:ServerAlias[$Matches[1]])__$($Matches[2])"
            if ($ref.ContainsKey($cand)) { $c = $cand }
        } elseif ($t -match '^mcp__' -or $t -in 'Read', 'Write', 'Edit', 'Glob', 'Grep', 'Bash') { $c = $t }
        if ($c) { if ($c -notin $mapped) { $mapped += $c } } else { $unmapped += $t }
    }
    @{ mapped = $mapped; unmapped = $unmapped }
}
