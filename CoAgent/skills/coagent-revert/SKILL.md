---
name: coagent-revert
description: Explicit command only. Revert this repo to the clean agent-agnostic CoAgent toolkit baseline (git tag toolkit-baseline). Default mode restores only the toolkit tooling (CoAgent/lib, Invoke-CoAgent.ps1, sources.json, toolcatalog.json, skills, docs/coagent) after test changes. Full mode also removes all project-specific files. Use only when the user asks to revert or reset the toolkit.
disable-model-invocation: true
---

Run from the repo root: `pwsh CoAgent/Revert-CoAgent.ps1 [-Full] [-Yes]` (the same as `Invoke-CoAgent.ps1 -Action Revert`, but this script is self-contained, so it still works when the rest of the tooling was damaged). It is destructive: never add `-Yes` before the user has seen the preview and confirmed.

1. Ask which mode the user wants if they did not say: **tooling only** (default) or **full** (`-Full`: tooling plus every project-specific file: `Source/` contents, `doc/`, `rules/`, handoff files, project README text, uncommitted changes).
2. Run the preview (no `-Yes`) and show the user the list of files that will be restored or deleted, with the counts.
3. For `-Full`: first recommend a backup of the project (zip of `Source/`, `doc/`, `rules/` and handoff files outside the repo) and wait for the user to confirm it exists or to decline it.
4. After an explicit confirmation, re-run the same command with `-Yes` and report the result.
5. Tooling mode does not touch the generated host files (`.claude`, `.github`, `.vscode`, `.mcp.json`). If the tooling changes could affect them, tell the user to run the `coagent-sync` steps (`-Action Link -AgentHost claude|copilot`) afterwards.

If `Revert-CoAgent.ps1` itself is damaged, the manual fallback for tooling mode is `git checkout toolkit-baseline -- CoAgent docs/coagent` (tell the user; it restores files but does not delete extra ones).

If the tag `toolkit-baseline` does not exist the command stops with an error; do not invent a baseline, tell the user.
