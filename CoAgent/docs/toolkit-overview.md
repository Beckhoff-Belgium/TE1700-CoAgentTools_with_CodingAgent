# Toolkit overview

## Purpose
TE1700 CoAgent has an open architecture: its agents, skills and MCP servers are plain files and executables installed with TwinCAT. The toolkit makes the same assets usable from another coding agent without changing them.

## Prerequisites
- Beckhoff TE1700 CoAgent installed on the machine, and PowerShell 7 (`pwsh`).
- Command-line Git installed and in `PATH`. It is assumed to be present to make full use of the kit: `/kit-revert` (and the baseline tag it uses) and `/kit-import-project` call it. The other skills do not.

## Layout
```
CoAgent/
  Invoke-CoAgent.ps1     single entry point (PowerShell 7)
  sources.json           where to look (install paths, MCP server definitions); editable
  lib/                   Common, Discover, Report, Import, Link, ToolMap
  skills/kit-sync/   the explicit sync skill (toolkit's own, not a CoAgent original)
  originals/             verbatim copies of imported CoAgent files (created by Import)
  manifest.json          what was imported: id, source, sha256, date (created by Import)
  selection.json         your import choices + firstRunPrompted flag (created by Select)
  reports/discovery.md   latest report (created by Report)
  generated/links.json   files the Link step wrote, so it never overwrites foreign files
CoAgent/docs/            CoAgent toolkit documentation (the only docs of this repo besides the root README.md)
AGENTS.md / CLAUDE.md    root instructions (managed block between coagent:begin/end markers)
Source/                  TwinCAT projects, never touched by the toolkit
```

## Rules the toolkit follows
- **Explicit sync.** Syncing happens only when the user types `/kit-sync` (or runs the script); the skill has `disable-model-invocation: true`, so the agent cannot start it itself. No hooks, no auto-update. Single exception: if no CoAgent tools are in the repo yet, the agent asks once whether to sync (`firstRunPrompted` in `selection.json`).
- **Nothing is copied before approval.** Report, then Select, then Import. `-WhatIf` previews Import, Link and Bootstrap.
- **Originals are verbatim.** Files in `originals/` are byte copies. Per-host files are generated from them; only frontmatter wiring (name, description, tool names) differs.
- **No invented names.** A tool id is mapped only if the mapping is known; anything else is dropped and reported as a `WARNING`.
- **Own files only.** Link overwrites only files it created itself (tracked in `generated/links.json`); other files are skipped unless `-Force`.
