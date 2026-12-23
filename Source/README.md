# TwinCAT source

All TwinCAT source files of the project go in this folder.

| Folder | Purpose |
|---|---|
| `sln\` | TwinCAT solution (`sln\<Project>.sln`) with its projects. See `sln\README.md` |
| `Compiled Library\` | PLC libraries that must be stored with the project, subfolders included. See `Compiled Library\README.md` |
| `TMC\` | `*.tmc` files that must be kept. See `TMC\README.md` |

## Git

`Source\.gitignore` keeps generated files (such as `_Boot\`, `_CompileInfo\` and `_Libraries\`) out of git. Libraries and `*.tmc` files are ignored too, except in these places:

- Libraries: anywhere under `Compiled Library\`.
- TMC files: directly in a `TMC\` folder (`ExternalTypes.tmc` is kept anywhere).

The coding agent changes the project through the TwinCAT CoAgent tools; see `CoAgent\docs\toolkit-overview.md` in the repo root.
