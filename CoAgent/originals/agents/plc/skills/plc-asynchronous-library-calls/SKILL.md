---
name: plc-asynchronous-library-calls
description: "Use when integrating or fixing asynchronous TwinCAT PLC library FBs: Execute/bExecute edges, Busy/Done/Error sequencing, cyclic servicing, retriggering, buffers, handles, timeouts or PLCopen CommandAborted. Not for synchronous functions, basic timers or every block with an Enable input."
domains: [plc]
---
# Integrate Asynchronous PLC Library Calls

## Establish the specific block's contract

Do not impose one generic FB handshake on every library. Read the target's
verified declaration and the relevant usage documentation first, reusing
evidence already in context. Record:

- The persistent FB instance and owning PLC task.
- Trigger style: edge-triggered `Execute`/`bExecute`, level-triggered `Enable`,
  method calls or a different documented interface.
- Which inputs are captured at start and which must remain valid while pending.
- Cyclic-call requirements and what resetting the trigger actually does.
- The actual success, failure, abort, validity and rearm conditions.
- Buffer ownership, size units, resource handles and timeout semantics.

For example, Tc2_System file blocks use `bBusy`, `bError`, `nErrId` and
operation-specific outputs. Tc2_MC2 command blocks use a different contract,
including `Busy`, `Done`, `Error`, `ErrorID` and often `CommandAborted`.
Do not invent a `Done` output on a file block or assume parameter names match.

## Structure the caller across PLC cycles

1. **Prepare:** validate application inputs and prerequisites; establish stable
   parameter/buffer storage and clear only the caller's previous transaction
   result according to its interface.
2. **Start:** generate the documented trigger once when the block can accept
   it. Keep FB state between scans, not in an ordinary method-local `VAR`.
3. **Pending:** continue calling the same instance as documented. Do not wait
   in a PLC loop, recreate the instance, retrigger continuously or stop servicing
   the block merely because the caller entered a new state.
4. **Finish:** evaluate the documented terminal status after the call for the
   transaction that was actually started. An initially FALSE `Busy` is not
   completion. Account for immediate completion; do not require observing TRUE
   in a later scan unless the specific contract guarantees it.
5. **Publish:** preserve the actual result/error code and validity/length fields
   before trigger reset or a new operation clears them. Distinguish success,
   failure, abort and "not attempted"; do not return success on a timeout.
6. **Rearm/clean up:** apply the documented reset/edge sequence, and release
   only resources actually acquired. Handle cleanup failures without losing the
   original error. Retry only when the operation and application policy permit it.

Use the project's existing state/status conventions. Decide deliberately how
requests arriving while pending are rejected, queued or coalesced; clarify
missing policy rather than silently dropping a request.

## Keep memory and resources valid

- An asynchronous API can retain a buffer address beyond the initiating call.
  Keep the buffer alive and stable for the required duration; do not pass an
  escaping method/function temporary or overwrite data still in use.
- Match requested byte counts to allocated storage. Consume returned byte counts,
  not assumed full-length transfers. A binary read does not itself establish a
  zero-terminated string or complete encoded character sequence.
- A returned handle is usable only after the documented successful acquisition.
  Keep dependent operations ordered: for file access, open successfully before
  read/write and close when the operation sequence no longer needs the handle.
- For `FB_FileRead`, `cbRead` is the actual byte count; documented `bEOF`
  indicates that no further bytes were read (`cbRead = 0`). A short read is
  not automatically an error or the same as a failed operation.
- An application watchdog or library timeout is not proof that external work
  was canceled or that a resource is now safe to reuse. Follow the specific
  completion/cancel/recovery contract; do not overwrite a pending FB instance.
- Keep ADS-using FB instances in their owning task. A mutex does not make an
  instance portable between task contexts.
- Runtime file paths refer to the addressed target's file system, not the
  developer's workspace. `FB_FileOpen` does not accept a network path as a
  replacement for target addressing.
- Ordinary file FBs are not a guarantee of high-performance real-time logging.
  Their manual points to the dedicated logging product for that use case.

## Tc2_MC2-specific distinctions

Use these only for the documented MC2 family, not as universal library rules:

- A rising `Execute` edge starts a command and captures input parameters.
  Retriggering while Busy does not queue a fresh command on that instance.
  Call the FB cyclically while Busy.
- A falling `Execute` edge is not cancellation of the running command.
  If reset during execution, a terminal result can be present for only one
  PLC cycle; capture it rather than polling later from an unrelated task.
- `CommandAborted` is distinct from successful `Done` and from `Error`.
  `Busy = TRUE` with `Active = FALSE` is possible; Busy alone does not mean
  the axis is currently executing that command.
- `MC_Stop` is an explicit exception to usual terminal-status exclusivity:
  Done can coexist with Busy/Active while the axis remains locked. Resetting
  Execute is part of releasing that lock; Done alone is not "instance idle".
- `Enable`/`Valid` status readers have continuous behavior, not an Execute-edge
  transaction. Treat output validity according to their own contract.
- Buffered motion requires a separate command instance; do not try to change
  an active instance's parameters as if that schedules a second command.
- Preserve configured units and application interlocks. Do not automatically
  clear an axis/drive fault or resume motion to satisfy a retry loop; FB,
  communication, axis and drive errors require different handling.

## Verification

Trace idle/start/pending and every terminal/rearm path. Include immediate and
delayed completion, repeated requests, failure, timeout, aborted command, partial
data and cleanup failure where applicable. Check all FB call sites so an instance
is not accidentally called twice per scan or from different tasks.

Use source inspection and permitted staged/live compilation; explicitly report
that these do not verify external timing or effects. Do not run motion, perform
file operations, change runtime configuration or connect to a device merely to
exercise a skill example. No generic executable wrapper is supplied because the
verified block-specific contract must determine the implementation.

## Sources

- [Tc2_MC2: General rules for MC function blocks](https://infosys.beckhoff.com/content/1033/tcplclib_tc2_mc2/70043531.html),
  including the MC_Stop exception, trigger semantics and Busy/Active distinction.
- [TwinCAT 3 PLC Library: Tc2_System](https://infosys.beckhoff.com/content/1033/tcplclib_tc2_system/index.html),
  sections "FB_FileOpen" and "FB_FileRead" for file addressing, trigger/status,
  handles, byte counts and EOF.
- TE1000, *TwinCAT 3 | PLC*, chapter 14 for ADS task affinity.

Guidance is curated in original language; callable interfaces still come from
the target-referenced library. Use `search_docs` / `read_section` with the library
and section title for unresolved behavior instead of reading an entire manual.
