# Sources and originals

The public documentation page "System architecture" of the TE1700 manual only contains an introduction, so the toolkit reads the installed files. Paths are in `CoAgent/sources.json` and can be edited.

| Kind | Source (installed with TwinCAT) | Stored under `originals/` |
|---|---|---|
| agent, orchestrator, skill | `...\Functions\TwinCAT-CoAgent\python\data\agents\` (`learn.md`, `plc\*.md`, `plc\skills\*\SKILL.md`) | `agents\...` |
| HMI agent docs | `...\CoAgentAddons\HMI\dist\agents\**\Agents.md` | `hmi\agents\...` |
| HMI host renderings (vendor-made) | `...\HMI\dist\host-agents\{claude,copilot,theia}`, `dist\host-skills\copilot` | `hmi\host-agents\...`, `hmi\host-skills\...` |
| HMI resources | `...\HMI\resources\{registration,tools,control-catalog,extension-api}.json` | `hmi\resources\...` |
| Vendor guidance (agent definitions per MCP server) | `%ProgramData%\Beckhoff\TwinCAT\Functions\CoAgentAddons\<addon>\agents.md` (CoAgentSearch, TcCoAgentWorkbench, TcCoAgentAds with 6 sub-agents, TcRagServer, TcTestClientMCPServer, MTP-MCP-Server) | `guidance\...` |
| Vendor MCP configs | `%ProgramData%\...\CoAgentAddons\<addon>\mcp.json` | `mcp-config\...` (launch command, args, env of each server are taken from these) |
| MCP servers | definitions in `sources.json` (Workbench, CoAgentSearch, Ads, RAG, HMI), detected by file presence | `mcp\<name>.json` (definition, not a vendor file) |

Excluded from the ProgramData folder (`guidanceExclude` in `sources.json`): `BA-CoAgent-Coding` (unrelated to this project, user decision), `plc\*\agents.md` (byte-identical to the imported `agents\plc\*.md`, checked by hash), and the documentation index, logs and databases. `MTP-MCP-Server`, the `hmi` MCP server and `TcTestClientMCPServer` (only found when TF1140 is installed) are preselected as imported; `defaultOff` in `sources.json` is empty but can list names to preselect as not imported. If the `hmi-mcp-setup` skill also registered the `hmi` server at user scope, deselect it in the sync to avoid a duplicate registration.

Not imported: the CoAgent UI (`frontend`), the Visual Studio extension (`TwinCAT-CoAgentVS`), `PlcMcpServer` (DLLs only, no standalone launcher found), Feather icon SVGs, and the host renderings already installed in `~\.claude` (used as reference only, for the tool-name mapping).

## Known limits
- **No MCP server data is kept in the repo template.** `originals\mcp\`, `originals\mcp-config\` and the generated `.mcp.json` are created only by a sync on the machine where the servers are installed. Discovery reads the servers defined in `sources.json` (found by their `detect` path) and additionally every server defined in a vendor `mcp.json` under `guidanceRoot` that `sources.json` does not cover, so any CoAgent add-on installed on that machine is offered. Vendor `mcp.json` files are no longer copied.
- Launch commands now come from the vendor `mcp.json` files where they exist (Workbench, CoAgentSearch, Ads, TestClient, MTP). `tc-rag-server` has no `mcp.json`; its command, args and env come from `postinstall\mcp_register.ps1`. It connects but exposed no tools in the last test (cause unconfirmed). Status per server is in `sources.json` and Link warns about servers that are neither tested nor from a vendor config.
- The Ads server is started with the vendor's options, which include `AllowWriteOperations=true` (with `RequireExplicitWriteConfirmation=true`, write audit log and a rate limit). Review them in `CoAgent/originals/mcp-config/TcCoAgentAds/mcp.json`.
- The original `plc\*.md` agents (for example `coder-fs`) are written for CoAgent's file-system style `/plc` access and `builtin__*` tools. The renderings CoAgent installs for Claude use the Workbench MCP tools instead. The originals are therefore imported verbatim, but some of their tools have no equivalent in a host agent (see [adapters](adapters.md)).
- `mcp_server_config.json` of CoAgent did not exist on the machine used to build this, so it is not a source.
