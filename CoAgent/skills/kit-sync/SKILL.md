---
name: kit-sync
description: Explicit command only. Sync this repo with the installed TE1700 TwinCAT CoAgent tools (agents, skills, MCP servers) - shows what was found, what is missing in the repo and what changed, lets the user choose, then imports and links them. Use only when the user asks to sync/update CoAgent tools, or once when the repo has no CoAgent tools yet and the user agreed.
disable-model-invocation: true
---

Run the toolkit from the repo root with `pwsh CoAgent/Invoke-CoAgent.ps1 -Action <Action>`. Do not run any step the user has not asked for, and never copy or overwrite anything before the user approved the selection.

1. `-Action Report` and show the user the three lists from `CoAgent/reports/discovery.md`: **Found**, **Missing in repo**, **Changed** (with diffs). Mention the MCP launch commands flagged as unverified. MCP servers are never stored in the repo template: they are discovered on the machine running the sync (from `sources.json` and from every vendor `mcp.json` under the CoAgent add-ons folder) and only those found installed are offered.
2. `-Action Select`, then let the user decide per item: ask which kinds/items to import (or have them edit `CoAgent/selection.json`, `"import": true|false`). Default to nothing beyond their answer.
3. Preview with `-Action Import -WhatIf`, then run `-Action Import` after the user confirms.
4. Link to the host agent that is running: `-Action Link -AgentHost claude` (Claude Code) or `copilot` (GitHub Copilot CLI) or `generic`. Preview with `-WhatIf` first. Relay every `WARNING:` line (unmapped tools, unverified MCP commands, skipped files).
5. Tell the user to restart the agent session so new agents, skills and MCP servers load.

First-run case: if the repo has no CoAgent tools yet and the user has not been asked, ask once whether to sync, run `-Action MarkPrompted`, and continue only on yes.

Never edit files under `CoAgent/originals/`; they are verbatim vendor copies.
