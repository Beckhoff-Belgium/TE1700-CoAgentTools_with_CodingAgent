# TwinCAT project template

Template repository for TwinCAT 3 projects with the Beckhoff TE1700 CoAgent coding-agent toolkit.

## Contents

| Folder | Purpose |
|---|---|
| `Source\` | TwinCAT solution goes here. Details: `Source\README.md` |
| `CoAgent\` | Coding-agent toolkit (Beckhoff TE1700 CoAgent agents, skills, MCP servers, helper scripts). See `docs\coagent\toolkit-overview.md` |
| `docs\coagent\` | Toolkit documentation (workflow, sources, adapters, revert/import) |

## Using this template

1. Create a new repository from this template and rename it.
2. Put the TwinCAT solution in `Source\` and update this README.
3. Adjust the LICENSE copyright holder.

## Using the coding agent

1. Open the solution in XAE, then start the coding agent in a terminal at the repo root (`AGENTS.md`, `CLAUDE.md` and `.mcp.json` are already there).
2. To link the installed CoAgent tools, ask the agent to run the `coagent-sync` skill. See `docs\coagent\workflow.md`.

## Git

The root `.gitignore` decides whether the agent configuration (`CoAgent\`, `docs\coagent\` and the root entry files) is stored in the repository; TwinCAT files in `Source\` follow `Source\.gitignore`.
