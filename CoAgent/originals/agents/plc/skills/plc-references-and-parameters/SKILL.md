---
name: plc-references-and-parameters
description: "Use when designing or fixing TwinCAT ST VAR_IN_OUT, VAR_IN_OUT CONSTANT, REFERENCE TO, REF=, pointer parameters, invalid references, escaping temporary addresses or pointer validity across Online Change. Not for ordinary value-only parameters."
domains: [plc]
---
# PLC References and Parameter Passing

## Choose the contract before the syntax

1. Read the declaration and callers within the target PLC. Establish whether
   the operation needs a value copy, mandatory borrowed data or a nullable
   binding, and whether it may modify the caller's object.
2. Establish the object's owner and lifetime. Keep a borrowed address/reference
   no longer than its target exists. Method/function locals and `VAR_TEMP`
   must not escape through a retained FB member, return value or property.
3. Preserve public interfaces unless the task requires a change. Verify
   library declarations with target-scoped library lookup; do not rewrite a
   library interface to match a preferred parameter style.

| Requirement | Usual choice | Constraint |
|---|---|---|
| Independent value | `VAR_INPUT` | Ordinary value parameters are copied; references/pointers still denote another object |
| Mandatory read/write borrowed object | `VAR_IN_OUT` | Caller supplies a writable actual variable on each call |
| Mandatory read-only borrowed object | `VAR_IN_OUT CONSTANT` | Callee cannot write through this parameter |
| Rebindable, potentially unassigned typed alias | `REFERENCE TO T` | Bind and validate before access |
| Address arithmetic or an API requiring an address | `POINTER TO T` | Validate ownership, bounds and lifetime explicitly |

Prefer `VAR_IN_OUT` for mandatory by-reference parameters where possible.
Do not introduce a pointer merely to avoid deciding the parameter contract.

## Binding is not value assignment

- `refValue REF= nValue` binds the reference to `nValue`.
- `refValue := nValue` writes into the already-referenced object.
- `nValue := refValue` reads the referenced value.
- `refA := refB` copies the value, not the binding.
  `refA REF= refB` makes both reference the same object.
- A `REFERENCE TO` input passed in a call uses `:=` at the call site:
  `fbWriter(refTarget := nValue, nNewValue := 42)`.
  This call-site binding is distinct from a standalone value assignment.
- `pValue := ADR(nValue)` assigns a pointer; `pValue^` dereferences it.
  Pointer indexing `pValue[i]` advances by `i * SIZEOF(base type)` and
  dereferences; it does not establish that the index is within an allocation.

```iecst
FUNCTION_BLOCK FB_WriteReferencedValue
VAR_INPUT
    refTarget : REFERENCE TO DINT;
    nNewValue : DINT;
END_VAR
VAR_OUTPUT
    bWritten : BOOL;
END_VAR

bWritten := FALSE;
IF __ISVALIDREF(refTarget) THEN
    refTarget := nNewValue;
    bWritten := TRUE;
END_IF
END_FUNCTION_BLOCK
```

Here an unbound target is an explicit outcome, not a successful write.
`__ISVALIDREF` checks nonzero binding, not object lifetime or memory ownership.
For pointer/interface null checks use `<> 0`; never apply `__ISVALIDREF`
to an interface variable. Use nested conditions or `AND_THEN` when a subsequent
condition accesses the target; ordinary `AND` does not short-circuit.

## Parameter restrictions

- Supply every `VAR_IN_OUT` actual argument at each call. Do not access it
  externally as `fbInstance.inOutMember`.
- A direct method/property/transition call does not bind the enclosing FB's
  `VAR_IN_OUT`. It can reach an unbound parameter before a body call (C0371).
  Prefer the member's own parameter contract or use the documented validity
  handling before access; mandatory arguments on body calls do not protect
  this separate call path.
- Writable `VAR_IN_OUT` cannot take a literal, constant variable or bit address.
  A bit needs an explicit temporary read/call/write-back if the task permits
  that behavior; account for concurrent writers before introducing it.
- Properties cannot generally be passed as `VAR_IN_OUT` arguments. The
  documented exception is a reference-returning property whose referenced
  object remains valid beyond the property call.
- `VAR_IN_OUT CONSTANT` accepts string/WSTRING literals and variables of
  varying lengths. Do not generalize this to arbitrary numeric literals:
  non-string constants have compiler-option restrictions.
- Avoid arrays of references, pointers to references, references to references
  and references to BIT; these are invalid reference declarations.
- For writable string parameters, match declared capacities where possible;
  never assume read-only string flexibility makes writable buffers compatible.

## Online Change and lifetime

Establish the target build; ask the human if it is not already known.
From TwinCAT 3.1 Build 4026, PLC pointers/references to symbol-described objects
inside PLC memory can be updated during Online Change. If a recognized symbol
is removed or changes type, its pointer is set to zero. Addresses without a
recognized symbol, hidden symbols and external memory are not covered.

The PLC project setting "Restore moved Pointers/References" is documented from
Build 4026.11. The coder cannot inspect or change settings: on builds exposing
this option, ask the human to confirm its value before relying on restoration.
If a change is needed, explain why and ask the human to make and confirm it.
Reuse applicable human confirmation for the current target. On earlier 4026
builds, consult the applicable documentation rather than requiring a nonexistent
checkbox or treating its absence as proof that restoration is unsupported.
Pause changes that depend on unresolved setting confirmation.

For earlier builds or uncovered objects, preserve or establish an appropriate
rebinding strategy. Cyclic `ADR`/`REF=` rebinding to a known live static object
is one documented approach; do not indiscriminately overwrite owned dynamic
allocation pointers. Do not remove existing rebinding merely because the
target is 4026. Never perform an Online Change just to verify this skill.

## Verification and sources

Inspect every affected caller, unbound-input behavior, aliasing and temporary
lifetimes. Check version assumptions and report unavailable target evidence.
Compile only as permitted by the active staged/live write mode; source read-back
does not prove address validity at runtime.

Curated from TE1000, *TwinCAT 3 | PLC*, sections 16.2.4 "Input/Output Variables -
VAR_IN_OUT, VAR_IN_OUT CONSTANT", 16.5.12 "POINTER", 16.5.15 "REFERENCE",
7.4.4-7.4.5 (member access to FB-level VAR_IN_OUT), 11.1 "Performing an Online Change", 17.4.5.2 "Settings tab", and 18.3.5.4
"Pointers, references, interfaces". The detailed 16.5.12/16.5.15 Build 4026 rules qualify the general
cyclic-rebinding advice. Use `search_docs` / `read_section` for these sections.
