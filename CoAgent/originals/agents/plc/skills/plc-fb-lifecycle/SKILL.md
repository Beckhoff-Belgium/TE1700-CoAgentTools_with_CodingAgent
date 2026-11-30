---
name: plc-fb-lifecycle
description: "Use when writing or fixing TwinCAT FB_init, FB_reinit, FB_exit, initialization order, VAR_INST, method-local timers or stateful FBs that reset on every call, or state/resource handling across Online Change. Not needed for cyclic edits without lifecycle or state-lifetime concerns."
domains: [plc]
---
# PLC Function Block Lifecycle

## Establish the operating case

1. Read the FB, its base classes, affected instances and callers in the target
   PLC. Distinguish normal cyclic execution, first/new download, restart and
   Online Change; do not treat them as equivalent initialization events.
2. Identify state that must survive, state to recompute, owned allocations and
   borrowed resources. Check who releases or transfers each resource.
3. Determine whether the change affects only implementation or the instance
   declaration/layout. A code-only Online Change does not replace instance
   data and does not call `FB_exit`, `FB_init` or `FB_reinit` for that change.
4. Preserve the project's reset/error conventions. Do not turn a requested
   reset into a call to a system lifecycle method.

## State lifetime is not method lifetime

- Ordinary method `VAR` data, including locally declared FBs, is temporary and
  reinitialized on each method call. A timer or stateful helper placed there
  does not retain state between calls.
- Persistent-across-calls state belongs in the enclosing FB instance or,
  for method-private instance state, a method's `VAR_INST`.
  `VAR_INST` is allowed in FB methods, not arbitrary functions/program methods.
- Do not retain addresses of method locals after the call. For state that must
  survive restart or download, use the separate remanent-state rules; ordinary
  FB instance state alone is not durable storage.

## Lifecycle contracts

| Method | Contract |
|---|---|
| `FB_init : BOOL` | Standard implicit initialization has already run before its user body. Inputs include `bInitRetains` and `bInCopyCode`; additional initialization inputs are supplied at instance declaration |
| `FB_reinit : BOOL` | If implemented, runs after the instance copy during a declaration-changing Online Change |
| `FB_exit : BOOL` | If implemented, runs before removal of the old instance; `bInCopyCode` distinguishes copy-related exit from other removal |

Keep the documented BOOL return type and standard inputs. Do not add output
variables. The runtime ignores return values on implicit calls: returning FALSE
is not an initialization veto or sufficient error reporting. Record/report
initialization failure through the project's explicit status mechanism.

Do not explicitly invoke these methods as ordinary reset helpers. In particular,
an explicit `FB_init` repeats implicit initialization, including nested instances,
and can lose resources or state. Use an ordinary application reset method for
the requested subset of state instead.

## Initialization and copy order

- `FB_init` cannot rely on values supplied later through external instance
  initialization, such as `fbExample := (nInput := 12)`, or normal cyclic calls.
  Supply required initialization data through additional `FB_init` inputs.
- If initialization must use external declaration assignments, the documented
  `call_after_init` mechanism requires the attribute on both FB and method.
  Inspect its full contract before adding it; it does not mean "after copy".
- For an instance-copying Online Change, the documented sequence is old
  `FB_exit(TRUE)`, new `FB_init(FALSE, TRUE)`, external declaration assignments,
  `call_after_init`, copy old values, then new `FB_reinit`.
  Thus changes made before the copy can be overwritten by copied state.
- For a first/new download, `FB_init` receives `(TRUE, FALSE)`; the manual's
  restart-without-new-download case uses `(FALSE, FALSE)`.
  These flags describe lifecycle handling, not proof of durable data recovery.
- Do not free a handle in `FB_exit` and then carry its stale value into the new
  instance. Decide deliberately whether a resource transfers or is recreated.
  Likewise avoid allocating in `FB_init` only to overwrite the address in copy.
- `no_copy` is an explicit exception to copying, not a generic state repair:
  affected variables keep their initialization values. Research it before use.

## Inheritance is asymmetric

- `FB_init` runs base first, then derived. Do not call `SUPER^.FB_init()`;
  the base initialization is automatic. A derived declaration must retain
  the base initialization inputs; further inputs may be added.
- `FB_exit` runs derived first, then base automatically. Do not add a duplicate
  base exit call.
- Base `FB_reinit` is not automatically chained like initialization/exit.
  If the base reinitialization is required, call `SUPER^.FB_reinit()` from the
  derived implementation in the appropriate order.

This complete virtual-file example repairs an address into instance-owned
static storage after copy. It is not a pattern for transferring owned dynamic
allocations or external handles. The TRUE results do not authorize deployment.

```iecst
FUNCTION_BLOCK FB_LocalBuffer
VAR
    aBuffer : ARRAY[0..15] OF BYTE;
    pBuffer : POINTER TO BYTE;
END_VAR

METHOD FB_init : BOOL
VAR_INPUT
    bInitRetains : BOOL;
    bInCopyCode : BOOL;
END_VAR

pBuffer := ADR(aBuffer[0]);
FB_init := TRUE;
END_METHOD

METHOD FB_reinit : BOOL

pBuffer := ADR(aBuffer[0]);
FB_reinit := TRUE;
END_METHOD
END_FUNCTION_BLOCK
```

## Verification and sources

Trace first download, replacement download, restart, implementation-only change
and instance-copying change separately. Check base/derived order, copied state,
resource ownership and error reporting. Address auto-update is documented from
Build 4026 and depends on symbol eligibility. The "Restore moved
Pointers/References" setting is documented from Build 4026.11. The coder cannot
inspect or change it: ask the human to confirm its value on builds exposing it,
or reuse applicable confirmation for the current target. Ask the human to make
and confirm any required change; pause dependent changes until confirmed.
For earlier 4026 builds, consult the applicable documentation rather than
requiring that checkbox. Do not remove manual repair merely because a target
is 4026.

Follow staged/live compilation rules. Do not download, restart, reset or perform
an Online Change just to validate this skill. A build does not test lifecycle
execution; report the operating cases that remain untested.

Curated from TE1000, *TwinCAT 3 | PLC*, sections 7.4.4 "Object Method",
11.1 "Performing an Online Change", 16.2.9 "Instance Variables - VAR_INST",
16.12.1-16.12.5 (lifecycle methods, operating cases and derived FBs), and
17.4.5.2 "Settings tab". Use `search_docs` / `read_section` for these sections.
The example is original and uses the virtual `/plc` member layout.
