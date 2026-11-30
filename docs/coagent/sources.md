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

Excluded from the ProgramData folder (`guidanceExclude` in `sources.json`): `BA-CoAgent-Coding` (unrelated to this project, user decision), `plc\*\agents.md` (byte-identical to the imported `agents\plc\*.md`, checked by hash), and the documentation index, logs and databases. `MTP-MCP-Server` and `TcTestClientMCPServer` are listed but preselected as not imported (`defaultOff`). The `hmi` MCP server is deselected for this project because the `hmi-mcp-setup` skill already registers it at user scope; deselecting an already imported item removes it from `originals/` and from the generated MCP config on the next Import and Link.

Not imported: the CoAgent UI (`frontend`), the Visual Studio extension (`TwinCAT-CoAgentVS`), `PlcMcpServer` (DLLs only, no standalone launcher found), Feather icon SVGs, and the host renderings already installed in `~\.claude` (used as reference only, for the tool-name mapping).

## Known limits
- Launch commands now come from the vendor `mcp.json` files where they exist (Workbench, CoAgentSearch, Ads, TestClient, MTP). `tc-rag-server` has no `mcp.json`; its command, args and env come from `postinstall\mcp_register.ps1`. It connects but exposed no tools in the last test (cause unconfirmed). Status per server is in `sources.json` and Link warns about servers that are neither tested nor from a vendor config.
- The Ads server is started with the vendor's options, which include `AllowWriteOperations=true` (with `RequireExplicitWriteConfirmation=true`, write audit log and a rate limit). Review them in `CoAgent/originals/mcp-config/TcCoAgentAds/mcp.json`.
- The original `plc\*.md` agents (for example `coder-fs`) are written for CoAgent's file-system style `/plc` access and `builtin__*` tools. The renderings CoAgent installs for Claude use the Workbench MCP tools instead. The originals are therefore imported verbatim, but some of their tools have no equivalent in a host agent (see [adapters](adapters.md)).
- `mcp_server_config.json` of CoAgent did not exist on the machine used to build this, so it is not a source.
