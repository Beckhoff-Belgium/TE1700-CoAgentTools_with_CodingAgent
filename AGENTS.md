<!-- coagent:begin -->
## TwinCAT CoAgent toolkit

This repo links the TE1700 TwinCAT CoAgent tools (agents, skills, MCP servers) to the coding agent started at the repo root. Toolkit and rules: `CoAgent/` and `docs/coagent/toolkit-overview.md`.

- Syncing with the installed CoAgent tools is an explicit command that only the user can start by typing `/kit-sync` (the skill is hidden from the agent's Skill tool). Never sync, update or import on your own.
- Host wiring is not stored in this repo: the folders of the coding agent (`.claude/`, `.github/`) are created on demand. If the skills `kit-sync` etc. are missing in the folder of the agent you are (`.claude/skills/` for Claude Code, `.github/skills/` for GitHub Copilot), run `pwsh CoAgent/Invoke-CoAgent.ps1 -Action Bootstrap -AgentHost claude` (or `copilot`). It links only the toolkit's own skills and imports no CoAgent content. Then ask the user to restart the session.
- Only exception: if `CoAgent/manifest.json` is missing or has no items AND `CoAgent/selection.json` does not contain `"firstRunPrompted": true`, ask the user ONCE whether to sync now, then run `pwsh CoAgent/Invoke-CoAgent.ps1 -Action MarkPrompted`. If they say yes, tell them to type `/kit-sync`, or read `CoAgent/skills/kit-sync/SKILL.md` and follow its steps (do not try to invoke it with the Skill tool). If they say no, do not ask again.
- Treat files under `CoAgent/originals/` as read-only vendor copies; change toolkit code instead.
- Three more explicit commands (never run them on your own): the `kit-reset` skill removes everything a sync produced and returns the toolkit to the empty, never synced state (the tooling stays); the `kit-revert` skill restores the toolkit tooling (or, with `-Full`, the whole repo) to the point in the git timeline the user marked as baseline with a git tag (default `toolkit-baseline`); the `kit-import-project` skill copies the project-specific files of an existing project into this repo. All three preview first and need the user's confirmation before applying.
<!-- coagent:end -->
