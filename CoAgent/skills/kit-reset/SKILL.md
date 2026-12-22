---
name: kit-reset
description: Explicit command only. Return the CoAgent toolkit to the empty, never synced state - removes everything a sync produced (imported originals, generated agents/skills/MCP config, manifest and selection entries, discovery report) and keeps the tooling and project files. Use only when the user asks to reset or empty the toolkit, for example before committing a clean template or handing the repo to another machine.
disable-model-invocation: true
---

Run from the repo root: `pwsh CoAgent/Invoke-CoAgent.ps1 -Action Reset [-Yes]`. It is destructive: never add `-Yes` before the user has seen the preview and confirmed. It needs no git (unlike `kit-revert`, which restores to the `toolkit-baseline` tag).

1. Run the preview (no `-Yes`) and show the user the list: files to delete, MCP entries to remove, what is cleared and what is kept.
2. State plainly what is lost: every imported agent, skill, guidance and HMI original, the generated and linked `.claude`/`.github` agents and skills (including the toolkit's own), the MCP servers in `.mcp.json`/`.vscode\mcp.json`, and the selection choices (`CoAgent\selection.json`, including `firstRunPrompted`, which goes back to false so the first-run question is asked again). A later `/kit-sync` rebuilds all of it from what is installed on that machine.
3. After an explicit confirmation, re-run with `-Yes` and relay the output.
4. Tell the user to restart the agent session so the removed agents, skills and MCP servers unload.

Kept: toolkit tooling (`CoAgent\lib`, scripts, `sources.json`, `toolcatalog.json`, `CoAgent\skills`), `CoAgent\docs`, `AGENTS.md` (managed block reduced to the bootstrap rules), `CLAUDE.md` (imports AGENTS.md), `.claude\settings.local.json`, and all project files. Nothing agent-specific stays: the toolkit's own skills in `.claude\skills` / `.github\skills` are removed as well, because the customer may use Claude Code or GitHub Copilot. The agent recreates its own wiring with `Invoke-CoAgent.ps1 -Action Bootstrap -AgentHost claude|copilot` (the rule is in `AGENTS.md`). `.claude\settings.local.json` may still list MCP server names under `enabledMcpjsonServers`; that is harmless.
