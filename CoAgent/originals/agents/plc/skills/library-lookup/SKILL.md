---
name: library-lookup
description: "Use to check target-PLC library availability or research non-basic or uncertain library interfaces and usage. Ordinary standard TON, TOF, TP, R_TRIG and F_TRIG calls need no signature lookup. Covers scoped lookup and reuse of verified signatures."
domains: [plc]
---
# PLC Library Lookup

## Identify the compilation unit

Use the PLC from the file you are editing: `/plc/<project>/<plc>/...`.
Pass `target_plc=<project>/<plc>` to `list_plc_libraries`, `search_plc_pous` and
`get_plc_library_info`. The ` Project` suffix is optional, and `<project>/` may be
left out when only one project holds a PLC of that name. If the name is ambiguous, use the exact project name
returned by the tool; never choose the first PLC or drop the filter to get a result.

A library referenced by a sibling PLC is not available to the target PLC.
Vendor libraries are read-only: call their blocks, do not reimplement them.

If the library family is unknown, the `plc-library-selection` skill provides a
capability map from the Beckhoff PLC Libraries catalog. Load it using its name
in the current skill catalog, including any addon namespace. A catalog candidate
is not proof of a reference, supported runtime configuration or license; continue
with target-scoped verification here. Do not load it merely to repeat a known
library choice.

## Find the declaration

Ordinary standard `TON`, `TOF`, `TP`, `R_TRIG` and `F_TRIG` calls may use the
familiar IEC interface without signature or documentation lookup. Target-PLC
library availability still matters. Look up the declaration if uncertain, if a
project symbol has the same name, if using a nonstandard variant, or if a compiler
diagnostic suggests an interface mismatch. Do not extend this exception to
motion, vision, communication or other library-specific APIs.

For interfaces that need verification:

1. Reuse a library list or signature already verified for this target and its
   referenced library version in the current conversation. Recheck after a
   solution, target or library-reference change, or if the evidence is no longer
   available. Model recollection alone is not verification.
2. Otherwise call `list_plc_libraries` for the target to establish the available
   libraries and versions.
3. Use `search_plc_pous` for the required symbol, restricted to its library when
   known. Do not repeat a lookup whose verified result is still in context.
4. Inspect the returned declaration, including types, input/output names,
   `VAR_IN_OUT` parameters and any methods or properties you will call. Do not
   infer a signature from a similar name or a different library version.

Search words are AND-matched against a POU's name: `find contour` narrows a
search; `TON R_TRIG` does not search for either of two separate blocks. Use
separate queries for separate symbols. Narrow with `kind` and `library` before
paging with `offset`. Use `match_in='signature'` to search parameters, method
names or declaration comments.

`get_plc_library_info` is useful for a small library or a specific `kind`.
For large libraries it returns a name overview; select a symbol with
`search_plc_pous` rather than retrieving every page.

## Find usage guidance only when needed

The declaration and library comments establish the callable interface. Use
`search_docs` and `read_section` for unresolved usage questions: call order,
state transitions, timing, defaults, error codes or examples. `get_doc_index`
shows the available documentation, and `grep_search` locates exact terms.
Do not fetch a second source merely to repeat an already verified declaration.

For asynchronous blocks, verify trigger, cyclic-call, completion, buffer-lifetime
and error semantics before adapting a call. The `plc-asynchronous-library-calls`
skill covers those integration checks; use its current catalog name if needed.
Not every library block follows the same Execute/Busy/Done contract.

If the needed library is not referenced by the target PLC and your tools include
`plc_add_library`, add the reference, then repeat `list_plc_libraries` and the
symbol lookup against the newly referenced version. Otherwise, or if the library
cannot be loaded or a symbol is absent, report that limitation.
Do not invent a replacement interface or claim the code will compile. Say that
documentation is unavailable only after checking both the library comments and
the available Information System documentation.