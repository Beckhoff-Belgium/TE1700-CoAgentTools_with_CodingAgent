# Sync workflow

Run from the repo root: `pwsh CoAgent/Invoke-CoAgent.ps1 -Action <Action>`. Normally the `kit-sync` skill does this for you; start it by typing `/kit-sync` yourself (the agent cannot invoke it).

| Step | Action | Writes | Notes |
|---|---|---|---|
| 0 | `Bootstrap -AgentHost claude\|copilot` | the toolkit's own skills in `.claude/skills` or `.github/skills` (only the chosen host), `AGENTS.md` block, `CLAUDE.md` | Toolkit's own assets only; no CoAgent content. The template ships without host folders; the agent runs this itself when its skills are missing (rule in `AGENTS.md`). |
| 1 | `Discover` | nothing | Lists everything found in the install folders. |
| 2 | `Report` | `reports/discovery.md` | Three lists: **Found**, **Missing in repo**, **Changed** (line diff against the imported original). Also versions seen, reference renderings already on the machine, and MCP commands you should verify. |
| 3 | `Select` | `selection.json` | One entry per item with `"import": true/false`. New items default to true (MCP servers only if found on disk). Existing choices are preserved. |
| 4 | `Import [-WhatIf]` | `originals/`, `manifest.json` | Copies only selected, new or changed items. Unchanged items are skipped. |
| 5 | `Link -AgentHost claude\|copilot\|generic [-WhatIf]` | host files, `generated/links.json` | See [adapters](adapters.md). |

## Link to Claude Code, GitHub Copilot CLI or another agent

| Agent | Command | Writes |
|---|---|---|
| Claude Code CLI | `-Action Link -AgentHost claude` | `.claude/agents`, `.claude/skills`, `.mcp.json`, `AGENTS.md`, `CLAUDE.md` |
| GitHub Copilot CLI | `-Action Link -AgentHost copilot` | `.github/agents`, `.github/skills`, `.mcp.json`, `AGENTS.md` |
| Any agent that reads `AGENTS.md` | `-Action Link -AgentHost generic` | `AGENTS.md` block only |

To add a second agent, run steps 1 to 3 only if something is new (they are already done if you linked another host), then the `Link` command for that host (preview with `-WhatIf`) and restart the agent at the repo root. Hosts can coexist in one repo: they use different folders and share the imported originals. Inside an agent session type `/kit-sync` instead. The Copilot locations are not confirmed; check in the current Copilot CLI documentation where it reads custom agents and MCP configuration from.

## Updating
Run the same steps again. Report lists changed items with diffs; Select adds entries for new items; Import replaces only items you left selected. Because Import never runs on its own, official changes are never applied silently.

## Status and first-run question
`-Action Status` prints the number of imported items and whether the one-time first-run question is still due (no items imported and `firstRunPrompted` false). `-Action MarkPrompted` records that the question was asked.

## After linking
Restart the agent session so new agents, skills and MCP servers load.
