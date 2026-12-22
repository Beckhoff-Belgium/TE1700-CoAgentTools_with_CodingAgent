# TwinCAT CoAgent kit

Beckhoff TE1700 CoAgent coding-agent toolkit for TwinCAT 3 projects.

**New to coding agents? Start here:** read [`CoAgent\docs\introduction-to-coding-agents.md`](CoAgent/docs/introduction-to-coding-agents.md) first to get up to speed with the ideas.

## Why this template repository exists? 

### The problem
Teams often already use one general coding agent (for example GitHub Copilot or Claude Code). They then have two unattractive choices:
* Use only the general agent: it lacks TwinCAT knowledge and TwinCAT tools, so results are weaker.
* Use only the CoAgent: it is inside TwinCAT, but you lose your usual agent, workflow and tooling.

### The key fact
The CoAgent has an open architecture. Its agents, skills and MCP servers are plain files and programs installed with TwinCAT. They are not locked inside a closed box.
That means other agents can use them too. This template repository helps you set up an initial environment for your coding agent.
[`More Info`](CoAgent/docs/introduction-to-coding-agents.md#13-why-this-template-repository-exists)

## Quickstart: add the kit to a new repo

Before you start, make sure TwinCAT CoAgent and any optionally required MCP server are installed (to start with, no extra MCP servers are needed).

1. Create a new, empty repo for your project and open a terminal at its root. With TwinCAT XAE Shell, the simplest interface to your environment is a console prompt at the **repo root**.
2. Start your coding agent (Claude Code, GitHub Copilot, ...) there.
3. Tell the agent to use this kit by pointing it to its online git path, for example: `Set up the TwinCAT CoAgent kit from https://github.com/Beckhoff-Belgium/TE1700-CoAgentTools_with_CodingAgent in this repo.` The agent clones the kit to a temporary folder and runs `pwsh <clone>\CoAgent\Invoke-CoAgent.ps1 -Action Install -Target <this repo> -AgentHost copilot` (or `claude`). Install copies the toolkit (`CoAgent\`), never the kit's own `README.md` or `LICENSE`. If the repo has no code or docs folders yet, it also adds `Source\` (with its `.gitignore`) and `docs\`. It adds a 0BSD `LICENSE` only if the repo has none, and a `README.md` (what the import did, the repo structure and the next steps) only if the repo has none. It also links the kit skills for your agent.
4. Restart the agent session and type `/kit-sync` yourself (see "Using the agent kit").
5. Put your TwinCAT solution in `Source\` (or keep your existing layout).
6. Replace `<copyright holder>` in the generated `LICENSE` (or use your own license) and describe your project in the `README.md`.

Extra hints:
  * update powershell to powershell 7 if it is not already installed, you might need to restart your pc
  * you will need to install a CLI version of CoPilot, Claude Code, Codex... so you can start it in the console, you might need to restart your pc
  * the console itself works best when the visual studio environment is set to dark mode
  * there is a glitch inside Visual Studio that scrambles the console text once you start the agent. Just resize the console windows a little and it will be ok

## Contents

| Folder | Purpose |
|---|---|
| `Source\` | TwinCAT solution goes here. Details: `Source\README.md` |
| `CoAgent\` | Coding-agent toolkit (Beckhoff TE1700 CoAgent agents, skills, MCP servers, helper scripts). See `CoAgent\docs\toolkit-overview.md` |
| `CoAgent\docs\` | Toolkit documentation (workflow, sources, adapters, revert/import) |

## Using the agent kit

**Prerequisite: Beckhoff TE1700 CoAgent must be installed on this machine.** The toolkit only links the agents, skills and MCP servers of that installation into this repo; without it there is nothing to sync.

**Prerequisite: command-line Git must be installed on this machine** (`git` available in your `PATH`). It is assumed to be present to make full use of the kit: `/kit-revert` (with its baseline tag) and `/kit-import-project` call it. Check with `git --version`.

1. Open the solution in XAE, then start the coding agent (Claude Code or GitHub Copilot) in a terminal at the repo root. Only `AGENTS.md` and `CLAUDE.md` come with the kit; the agent-specific folders (`.claude\`, `.github\`) and `.mcp.json` are created on demand.
2. **Set up the agent wiring once.** The skills below only exist after the toolkit's own skills are linked for your agent. `AGENTS.md` tells the agent to do this itself when they are missing; you can also run it yourself: `pwsh CoAgent\Invoke-CoAgent.ps1 -Action Bootstrap -AgentHost claude` (or `copilot`). It imports nothing. Restart the agent session afterwards.
3. **Sync the kit by typing `/kit-sync` yourself in the agent prompt.** The agent cannot start these skills on its own (they are explicit user commands), so asking it to "run the skill" does not work. Restart the agent session afterwards. See `CoAgent\docs\workflow.md`.

### Skills of the kit

All four are explicit commands: you type them, the agent never runs them on its own. The ones that delete things preview first and change nothing until you confirm.

| Skill | What it does | Needs git | Details |
|---|---|---|---|
| `/kit-sync` | Finds the CoAgent tools installed on this machine (agents, skills, MCP servers), shows found / missing / changed, lets you choose, then imports and links them for your agent. MCP servers are discovered on the machine it runs on, never stored in the kit. | no | `CoAgent\docs\workflow.md` |
| `/kit-reset` | Empties the kit of everything a sync produced: imported originals, generated agents, skills and MCP config (also the toolkit's own skills in `.claude\` and `.github\`), manifest and selection. Keeps the tooling, `AGENTS.md`, `CLAUDE.md` and your project files. The agent recreates its wiring afterwards (step 2). | no | `CoAgent\docs\revert-and-import.md` |
| `/kit-revert` | Goes back to a point in the git timeline that you set yourself as the baseline (a git tag, default `toolkit-baseline`). Default mode restores only the toolkit tooling; `-Full` resets the whole repo to that point and deletes everything added since, project files included (make a backup first). | yes, plus the tag | `CoAgent\docs\revert-and-import.md` |
| `/kit-import-project` | Copies the project-specific files of an existing TwinCAT project (`-From <folder>`) into this repo, never agent files. | yes (to read the source folder's file list) | `CoAgent\docs\revert-and-import.md` |

Use `/kit-reset` to empty the kit of synced content (for example before committing or handing the repo on); use `/kit-revert` to return to a commit you marked yourself.

## Git

Command-line Git is assumed to be installed on the system to make full use of the kit (see the prerequisites above). Without it, `/kit-revert` and `/kit-import-project` cannot work; the other skills do not call it.

The root `.gitignore` decides whether the agent configuration (`CoAgent\` and the root entry files) is stored in the repository; TwinCAT files in `Source\` follow `Source\.gitignore`.
