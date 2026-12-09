# Revert and import a project

Two explicit commands, both available as skills (`kit-revert`, `kit-import-project`) and as script actions. Both preview first; nothing is changed without `-Yes`. The agent never runs them on its own.

## Revert to the clean toolkit

`pwsh CoAgent/Revert-CoAgent.ps1 [-Full] [-Yes]` (or `Invoke-CoAgent.ps1 -Action Revert ...`, which hands over to it)

**Requires command-line Git** installed and in `PATH`, and a git repository with the baseline tag. Without Git, use `/kit-reset` instead.

`Revert-CoAgent.ps1` is self-contained and loads nothing from `CoAgent/lib`, so it still runs after the tooling was broken during testing. If even that file is damaged, restore by hand: `git checkout toolkit-baseline -- CoAgent docs/coagent`.

The baseline is a point in the git timeline that the user sets by tagging a commit; the kit does not define it. The default tag name is `toolkit-baseline` (`baselineTag` in `sources.json` changes the name). Typically it marks a commit where the repo is a pure toolkit with no project files, but it can be any commit the user wants to be able to return to. Set it with `git tag toolkit-baseline <commit>`. The command stops if the tag does not exist.

| Mode | Restores | Leaves alone |
|---|---|---|
| default (tooling only) | the paths in `toolkitPaths` (`CoAgent/lib`, `Invoke-CoAgent.ps1`, `Revert-CoAgent.ps1`, `sources.json`, `toolcatalog.json`, `skills`, `docs/coagent`): modified files are restored, files added since the baseline are deleted | project files, generated host files, selection and manifest |
| `-Full` | the whole tree: everything tracked is restored to the baseline, files added since are deleted, untracked files are deleted, ignored build files under `Source/` are deleted | `.git` |

Use it after testing changes in the tooling. After a tooling revert, run `-Action Link -AgentHost claude|copilot` if the generated host files should be regenerated. `-Full` removes project work: make a backup first (the skill asks for one).

Revert changes the working tree and the index, not the history. If project files were already committed, the revert shows up as changes against `HEAD` (deleted project files, restored tooling) that you commit yourself. With a broken `sources.json` the script warns and falls back to built-in defaults for the tag name and the tooling paths.

To move the baseline, for example after you accept a new toolkit version: `git tag -f toolkit-baseline <commit>`. To empty the kit of synced content without git, use `/kit-reset` instead (next section).

## Reset to the empty state

`/kit-reset` (`pwsh CoAgent/Invoke-CoAgent.ps1 -Action Reset`, preview first, `-Yes` to apply) returns the toolkit to the empty, never synced state without needing git: it deletes `CoAgent/originals/`, the generated agents, skills and MCP config listed in `generated/links.json`, the discovery report, clears `manifest.json` and `selection.json` (`firstRunPrompted` goes back to false) and reduces the managed block in `AGENTS.md` to the bootstrap rules. It keeps the tooling, `docs/coagent`, `AGENTS.md`, `CLAUDE.md`, `.claude/settings.local.json` and all project files. Nothing agent-specific stays (the toolkit's own skills in `.claude/` and `.github/` are removed too): the agent recreates its wiring with `-Action Bootstrap -AgentHost claude|copilot`, as `AGENTS.md` tells it. A later `/kit-sync` rebuilds everything from what is installed on that machine. Unlike `/kit-revert` it does not restore edited tooling files.

## Import an existing project

`pwsh CoAgent/Invoke-CoAgent.ps1 -Action ImportProject -From <folder> [-Yes] [-Force]`

**Requires command-line Git** installed and in `PATH`: the script asks git for the source folder's file list, whether or not that folder is a git repo.

Copies the project-specific files into this repo:

- **Solution and source** to `Source/`. If the source folder has a `Source/` it is kept 1:1; otherwise the top-level folders that contain `.sln`, `.tsproj` or `.plcproj` files (and root `.sln` files) go to `Source/`.
- **Documentation, programming and conversion rules, handoff notes** (`doc/`, `docs/`, `rules/`, root `*.md`, and any other project file) keep their relative path.
- If the source is a git repo its own `.gitignore` decides what is a build artifact; otherwise the `importNoise` patterns in `sources.json` apply.

Never imported (`importExclude`): `.git`, `.claude`, `.github/agents|skills|prompts|instructions`, `copilot-instructions.md`, `.mcp.json`, `.vscode/mcp.json`, `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `.copilot`, `.cursor`, `.coagent`, `CoAgent/`, `docs/coagent/`, `.vs`. They are listed in the preview so you can see what was skipped, and any `AGENTS.md` or `CLAUDE.md` is flagged because it may hold project instructions you want to port by hand.

Never written (`importProtected`): root `.gitignore` and `.gitattributes`, `Source/.gitignore`, `CoAgent/`, `docs/coagent/`, `AGENTS.md`, `CLAUDE.md`, `.claude`, `.mcp.json`. Other files that already exist with different content are reported as conflicts and skipped unless `-Force`. The root `README.md` is replaced only while it still contains the "only a placeholder" notice.

Close the TwinCAT solution in XAE before importing, and do not run it against the folder that is open in XAE.
