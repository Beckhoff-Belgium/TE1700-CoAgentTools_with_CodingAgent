---
name: coagent-import-project
description: Explicit command only. Import the project-specific files (TwinCAT solution/source, documentation, programming and conversion rules, handoff notes) of an existing project folder into this repo. Agent-specific files (.claude, .github agents/skills, AGENTS.md, CLAUDE.md, MCP configs, .coagent, CoAgent) are never imported. Use only when the user asks to import a project and names the folder.
disable-model-invocation: true
---

Run from the repo root: `pwsh CoAgent/Invoke-CoAgent.ps1 -Action ImportProject -From <folder> [-Yes] [-Force]`. Ask for the folder if the user did not give it.

1. Make sure the TwinCAT solution is closed in XAE, both the source project and any copy under `Source/` in this repo.
2. Run the preview (no `-Yes`) and show the user: how the solution maps to `Source/`, the file counts per kind, the **conflicts** (target exists and differs) and **protected** files (never written, e.g. `.gitignore`, `Source/.gitignore`, `AGENTS.md`), and the list of agent-specific files that are not imported.
3. If the source has its own `AGENTS.md`, `CLAUDE.md` or similar, point out that it may contain project instructions; offer to port the relevant project section into this repo's `AGENTS.md` (below the managed block) by hand, but do not copy the file.
4. After the user confirms, run again with `-Yes`. Conflicts are skipped unless the user explicitly asks for `-Force`. The root `README.md` is replaced only while it still is the toolkit placeholder.
5. Afterwards suggest: review the imported README and docs for references to the source project's agent setup, and run the `coagent-sync` steps if the toolkit should be refreshed.

Never delete or edit the source project.
