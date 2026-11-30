---
name: plc-task-data-sharing
description: "Use when writing or fixing TwinCAT data shared between PLC tasks: races, inconsistent snapshots, TestAndSet, FB_IecCriticalSection, lock contention, deadlocks or synchronized buffer/process-image exchange. Not for ordinary single-task local state."
domains: [plc]
---
# PLC Multitask Data Sharing

## Inventory accesses before choosing a lock

1. Identify every task that can read or write the data, including indirect
   accesses through methods, properties and globally instantiated FBs. Search
   within the target PLC; source location alone does not establish task context.
2. Identify the consistency boundary: one value, a read-modify-write operation
   or a set of fields that must describe the same update.
3. Establish producer/consumer ownership and existing synchronization from the
   source. The coder cannot inspect or change task settings: ask the human for
   the relevant task assignments, priorities, cycle times and core allocation,
   reusing applicable confirmation already provided. Establish cycle budgets
   from that evidence rather than assuming a single task or core. If settings
   must change, ask the human to make and confirm the changes; pause dependent
   work until the required configuration is confirmed.
4. Choose whether a consumer may retry later, use an explicitly marked old
   snapshot or must wait. Clarify an unspecified contention policy before
   implementing a behavior-changing choice.

If several tasks access a data set and at least one writes, synchronize all
participating reads and writes. This applies on one CPU core as well as many.
An apparently atomic integer access does not make `n := n + 1` atomic or make
several reads a consistent snapshot.

## Choose an appropriate exchange mechanism

| Mechanism | Suitable context | Obligations |
|---|---|---|
| `TestAndSet` | A failed acquisition can be handled without blocking | All participants use the same shared flag; define retry/status behavior |
| `FB_IecCriticalSection` | Very short sections where waiting fits task budgets | All participants use the same shared lock instance; account for scheduler blocking and unsuccessful entry |
| PLC process-image exchange | One writer per exchanged data item | Requires task/process-image configuration and mapping, not just ST declarations |
| Synchronized buffers | Single-writer data exchange with a proven buffer protocol | Use existing verified ownership/synchronization; copying alone is not synchronization |

`TestAndSet` and `FB_IecCriticalSection` are Tc2_System library APIs. Verify
availability and exact declarations against the target PLC before writing their
calls, including any namespace and method return values. This skill does not
establish that a library is referenced or permit reimplementing its primitives.

## Correct mutual exclusion

- Atomic acquisition is the operation that grants access. Never split it into
  `IF NOT bLocked` followed by setting the flag, or ignore the returned result.
- `TestAndSet` returns TRUE when it acquires a previously free flag. FALSE
  means no access: do not read/write the protected data or clear another
  owner's flag. Retry in a later cycle or report the chosen contention status.
  Do not spin in a `WHILE` loop waiting for another task.
- Every accessor must use the same flag or lock object for that resource,
  not a copied flag or a separate lock instance for each task.
- Pair every successful acquisition with release on all exit paths.
  Early `RETURN`, exception paths and nested calls must not strand the lock.
  Do not release a lock that was not acquired by the current operation.
- `FB_IecCriticalSection.Enter()` may block in the scheduler until release;
  it is not a nonblocking try-lock just because its result is BOOL. Check
  unsuccessful entry too, including unsupported runtime/breakpoint cases.
  Pair successful entry with `Leave()` and handle its documented failure.
- Keep sections short and bounded. Copy the protected record to local storage,
  release, then do expensive processing. Do not hold locks over multiple PLC
  cycles, long I/O, waits or calls whose blocking behavior is unknown.
- Prefer one resource lock. If several are unavoidable, use one consistent
  acquisition order across all tasks and account for partial acquisition.
  Do not recursively acquire the same lock through a helper.

After verifying `TestAndSet` in the target PLC, this complete function shows a
nonblocking scalar snapshot. Every writer/reader must pass the same actual
shared flag and protect the same shared value. FALSE is explicit contention:
the caller must check it and must not consume `nSnapshot` as a fresh result.

```iecst
FUNCTION F_TryReadSharedValue : BOOL
VAR_IN_OUT
    bSharedLock : BOOL;
    nSharedValue : DINT;
END_VAR
VAR_OUTPUT
    nSnapshot : DINT;
END_VAR

F_TryReadSharedValue := FALSE;
IF TestAndSet(bSharedLock) THEN
    nSnapshot := nSharedValue;
    bSharedLock := FALSE;
    F_TryReadSharedValue := TRUE;
END_IF
END_FUNCTION
```

The example does not by itself synchronize existing unguarded callers. A
multi-field snapshot must copy the complete consistency unit under one lock.
Do not silently substitute zero or mark an old snapshot as newly acquired.

## Exchange and FB-instance boundaries

- The documented process-image and synchronized-buffer patterns require one
  writer per exchanged data set and transfer plain data, not FB instances,
  pointers, references or interface bindings.
- A Boolean "ready" flag or `MEMCPY` alone does not prove a record is consistent.
  Reuse a verified buffer protocol, including publication and reader ownership.
  Do not invent a lock-free protocol from assumed atomic writes.
- Copy only needed data and account for copy time in the cycle budget.
  Do not present the manual's practical data-volume guidance as a fixed limit.
- Process-image linking belongs to the I/O Mapper/configuration surface.
  Report an unresolved mapping requirement; writing `AT` declarations alone
  does not complete the exchange.
- An ADS-using FB instance must not be called from different task contexts.
  The manual identifies `ADSERR_DEVICE_INVALIDCONTEXT` (0x709/1801).
  Adding a mutex does not remove that task-affinity restriction; keep an owner
  task and exchange plain request/result data instead.

## Verification and sources

Inspect every reader/writer and lock identity. Trace success, failed entry,
early exits, nested acquisition and stale-data handling. Check single-core
preemption as well as multicore overlap; one uncontended run proves little.
Review task-cycle impact and ownership with the available target evidence.
Follow staged/live compilation rules. Do not change task configuration, start
tasks or alter a running machine to exercise contention. A build cannot prove
race freedom, absence of deadlocks or timing compliance; report those limits.

Curated from TE1000, *TwinCAT 3 | PLC*, chapter 14 "Multi-task data access
synchronization in the PLC", especially 14.1-14.3, and 18.3.6.3 "Multiple tasks".
Use `search_docs` / `read_section` for the mechanism's full requirements.
The example is original and is conditional on target-scoped API verification.
