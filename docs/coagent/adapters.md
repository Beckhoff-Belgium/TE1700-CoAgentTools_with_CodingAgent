# Host adapters and tool mapping

Link changes wiring only; agent and skill bodies are copied unchanged.

## Claude Code (`-AgentHost claude`)
| CoAgent asset | Result |
|---|---|
| agent `*.md` | `.claude/agents/coagent-<slug>.md`: frontmatter reduced to `name`, `description` (from `usage`), `tools` (mapped); CoAgent-only keys (`domains`, `delegatable`, `available_subagents`) are dropped; body verbatim |
| orchestrator | body placed verbatim in the managed block of `AGENTS.md` (Claude Code has no orchestrator agent type; it delegates with its own agent mechanism), followed by a toolkit-authored "Host adaptation" section (`$HostAdaptation` in `lib/Link.ps1`): the host keeps its own tools, CoAgent agents and MCP tools take priority where they cover the task, the "documentation agent" is `coagent-plc-docs-researcher-agent` on `infosys-search`. This applies to every host, because all read `AGENTS.md`. |
| skill | `.claude/skills/<name>/SKILL.md`, verbatim |
| HMI vendor renderings | `hmi/host-agents/claude/*.md` copied verbatim to `.claude/agents/` |
| MCP servers | merged into `.mcp.json` (`mcpServers`, `type: stdio`) |
| root | `AGENTS.md` managed block; `CLAUDE.md` containing `@AGENTS.md` |

## GitHub Copilot CLI (`-AgentHost copilot`)
Agents go to `.github/agents/coagent-<slug>.agent.md` (name, description, body; **no `tools` key**, so Copilot tool names are not guessed), skills to `.github/skills/<name>/SKILL.md`, HMI vendor renderings (`copilot`) copied verbatim. MCP servers are written to `.vscode/mcp.json` (`servers` shape from the HMI `registration.json`). You may want to verify in the current Copilot CLI documentation where it reads MCP configuration and custom agents from.

## Generic (`-AgentHost generic`)
Only the `AGENTS.md` managed block: orchestrator text plus an index of imported assets pointing at `CoAgent/originals/`. Use it for agents that read `AGENTS.md`.

## Tool mapping (Claude Code)
Implemented in `CoAgent/lib/ToolMap.ps1`.
- `ba-filesearch-mcp__X` becomes `mcp__infosys-search__X`, `sysman-mcp__X` becomes `mcp__TcCoAgentWorkbench__X` and `twincat-ads__X` becomes `mcp__TcCoAgentAds__X`, **only if** that exact tool is listed in `CoAgent/toolcatalog.json` (tool names observed on the live servers in Claude Code on 2026-11-29) or already appears in an agent file CoAgent installed for Claude (`~\.claude\agents`). Otherwise it is dropped and reported. Refresh `toolcatalog.json` when the servers change.
- Agents from the vendor guidance (`agents.md`) go through the same adapter as the PLC agents; the `available_subagents` key is dropped. `tools: []` in an original means no tools; a host agent file without a `tools` key inherits all tools, so Link warns (currently for the RAG agent).
- `builtin__` file tools use a small **proposed** table (read to Read, write to Write, edit/replace_lines/insert to Edit, list_directory to Glob, grep to Grep). It is a semantic match, not vendor documentation; review it.
- Without an equivalent, and therefore dropped with a `WARNING`: `builtin__delete_file`, `builtin__list_plc_libraries`, `builtin__search_plc_pous`, `builtin__get_plc_library_info`, `sysman-mcp__plc_remove_library`. The CoAgent-installed Claude agents note that the library tools do not exist in the Workbench.
- If none of an agent's tools can be mapped, the `tools` key is omitted (inherits all tools) and a warning says so.

The original file-system style coder (`coder-fs`) assumes `/plc` is mounted. In a host agent it works only through the mapped file tools and the Workbench tools; compare it with the CoAgent-installed `twincat-plc-coder` before relying on it.
