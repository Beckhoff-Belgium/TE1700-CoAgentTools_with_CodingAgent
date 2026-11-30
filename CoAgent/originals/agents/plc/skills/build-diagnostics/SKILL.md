---
name: build-diagnostics
description: "Use when compiling a PLC change before reporting it, or when the user requests a PLC build, compiler-error diagnosis or live-code verification. Covers write modes, build/diagnostic scope and interpretation without bypassing /plc source access."
domains: [plc]
---
# PLC Build Diagnostics

## Establish what a build can verify

Follow the current runtime instructions for the write mode. A `/plc` file read
alone does not prove that the file is live.

- In staged mode, edits are not in the live project until the user accepts them.
   Do not build to validate those pending edits. Read back the staged source and
   report compilation as pending acceptance. An explicitly requested build of
   the current live project is still allowed, but cannot validate staged edits.
- In direct-write mode, successful `/plc` writes are already in the project.
   Once a PLC change is complete, build the affected PLC and inspect its
   diagnostics without a separate user request, unless instructed otherwise;
   not after every edit. Other file writes may still be staged and are not
   validated by that build.

Build only when the required tools are available. If the active write mode is
unknown, do not assume your changes are live; build only when explicitly asked
to build the current live project. Respect any user or task instruction not to
build. For a request to inspect existing errors,
read the error list without silently starting a new build, and identify it as
the existing diagnostics. A skill does not grant tool permissions or bypass
approval. Never activate a configuration, log in, download code or start a PLC
as part of build verification.

## Resolve the live target

Project PLC source discovery, reads and writes stay exclusively on the `/plc`
file surface. Do not use `find_treeitems`, `plc_structure`, native System Manager
code tools or project XML to locate or edit POUs. I/O variable/channel discovery
and linking belong to the I/O Mapper, not the build workflow.

Follow the connected server's instructions and current tool schemas for build
and diagnostic scope and arguments. The current `plc_build` and `plc_errorlist`
require `path`: an exact System Manager tree address identifying the intended
PLC, for example `TIPC^PlcProj`, or its PLC project node. The optional `project`
selects the owning TwinCAT project, not the PLC within it. Omit `project` when
the server can select it unambiguously; do not omit the required PLC `path`.

Reuse an established address or resolve only the missing build/diagnostic
identity, never its POUs. Do not routinely enumerate projects or walk the tree.
System Manager tree addresses and `/plc` file paths are not interchangeable; do
not manufacture a tree address from a VFS name. Ask when the intended target
remains ambiguous; never silently choose another target.

Do not pass the bare PLC root or a node outside the intended PLC for a targeted
build. An unknown path is refused before building, but a valid non-PLC path can
still trigger a whole-solution build. The current `plc_errorlist` instead refuses
a path that does not resolve to a PLC project; do not use it as an all-PLC query.

Use the diagnostics returned by the build. Call `plc_errorlist` separately when
the task requests existing errors or the build response does not provide the
needed diagnostic detail. Keep diagnostic scope aligned with the intended
target and report any difference from build scope. Filter to fatal errors and
errors when only blockers are needed; include warnings when requested.

## Understand build scope and completion

With a usable XAE development-environment binding, the current tool builds the
selected PLC and returns its diagnostics. That response identifies `plc_name`
and `plc_project_path`. Prefer this targeted invocation; do not request a broad
build just to verify one PLC.

If the binding is unavailable or the PLC cannot be built through that path, the
tool can fall back to a whole-solution build. Its `plc_project_path` still scopes
the returned PLC diagnostics; that field alone does not prove a single-PLC
build. Report the scope established by the result, and do not imply that a
scoped error list covers every project compiled by the fallback. If scope is
unclear, say so. If the user forbids broader builds, explain the automatic
fallback limitation before invoking the tool; there is no strict single-PLC
guarantee in the current schema.

Do not promise that the IDE remains responsive during a large build, and do not
start parallel builds. A response with `still_running: true`, or a timeout
message saying the build continues, means verification is pending even if
`success` is false and all counts are zero. Do not start a replacement build or
claim completion. Read diagnostics after completion when that can be established;
otherwise report verification as pending. An empty error list is not a
completion signal.

## Interpret the result

Consider both the build output and the error list. An empty error list does not
override output saying the build failed. If they disagree, report verification
as inconclusive and keep the failure information; do not report success.
Warnings alone do not fail a completed build.

The error list contains stored compiler messages, not a compilation request.
Builds refresh that message store, so do not assume diagnostics from a previous
PLC build remain available after another build. Keep the target and known
build provenance with each result. A later empty list does not establish that
the requested PLC was compiled successfully or that staged edits were checked.

Attribute diagnostics by project, POU and source location. Fix only errors in
the requested scope. Do not assume every error is caused by your edits or that
every error is pre-existing. Separate confirmed new errors, unrelated errors
and uncertain attribution.

Summarize the target, whether the checked code was live, the build outcome and
remaining blockers. If tools are unavailable or the build was not run, state
that explicitly. A successful build proves compilation, not runtime behavior.