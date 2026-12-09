---
name: kit-revert
description: Explicit command only. Go back to a point in the git timeline that the user set as the baseline (a git tag, default name toolkit-baseline). Default mode restores only the toolkit tooling (CoAgent/lib, Invoke-CoAgent.ps1, sources.json, toolcatalog.json, skills, docs/coagent) to that point. Full mode resets the whole repo to it and deletes everything added since, project files included. Use only when the user asks to revert to the baseline; to empty the kit of synced content without git use kit-reset instead.
disable-model-invocation: true
---

The baseline is not fixed by the kit: it is a point in the git timeline that the user chooses and marks himself or herself with a git tag (default name `toolkit-baseline`, configurable as `baselineTag` in `CoAgent/sources.json`). Set it with `git tag toolkit-baseline <commit>` and move it later with `git tag -f toolkit-baseline <commit>`. Revert goes back to whatever commit the tag currently points at. If the user has not set a tag, tell them how; never pick a commit for them.

Run from the repo root: `pwsh CoAgent/Revert-CoAgent.ps1 [-Full] [-Yes]` (the same as `Invoke-CoAgent.ps1 -Action Revert`, but this script is self-contained, so it still works when the rest of the tooling was damaged). It is destructive: never add `-Yes` before the user has seen the preview and confirmed.

1. Ask which mode the user wants if they did not say: **tooling only** (default) or **full** (`-Full`: tooling plus every project-specific file: `Source/` contents, `doc/`, `rules/`, handoff files, project README text, uncommitted changes).
2. Run the preview (no `-Yes`) and show the user the list of files that will be restored or deleted, with the counts.
3. For `-Full`: first recommend a backup of the project (zip of `Source/`, `doc/`, `rules/` and handoff files outside the repo) and wait for the user to confirm it exists or to decline it.
4. After an explicit confirmation, re-run the same command with `-Yes` and report the result.
5. Tooling mode does not touch the generated host files (`.claude`, `.github`, `.vscode`, `.mcp.json`). If the tooling changes could affect them, tell the user to run the `kit-sync` steps (`-Action Link -AgentHost claude|copilot`) afterwards.

If `Revert-CoAgent.ps1` itself is damaged, the manual fallback for tooling mode is `git checkout toolkit-baseline -- CoAgent docs/coagent` (tell the user; it restores files but does not delete extra ones).

If the tag `toolkit-baseline` does not exist the command stops with an error; do not invent a baseline, tell the user.
