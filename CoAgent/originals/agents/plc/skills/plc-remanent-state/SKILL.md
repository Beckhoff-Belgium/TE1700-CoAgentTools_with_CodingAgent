---
name: plc-remanent-state
description: "Use when writing or fixing TwinCAT RETAIN/PERSISTENT data, restart/reset/download retention, power-loss recovery, persistent schema changes or boot-data validity. Not for state that only needs to survive successive cyclic calls."
domains: [plc]
---
# PLC Remanent State

## Define what must survive

1. Read existing declarations and every initialization/reset writer in the
   target PLC. Distinguish "keep between calls" from "recover after restart".
2. Establish the required events: restart, controlled shutdown, power failure,
   Reset cold, Reset origin, download and Online Change. Establish acceptable
   data age and what to do when recovery is missing, old or invalid.
3. Inspect existing save/recovery code. The coder cannot inspect or change
   settings: ask the human to confirm the target's retain storage, shutdown/UPS
   arrangement and relevant persistence/recovery settings, reusing applicable
   confirmation already provided. Pause changes that depend on missing evidence;
   never promise power-loss durability from a declaration alone.
4. Keep configuration, counters and application sequence state separate.
   Restoring a value does not establish that the physical process is in the
   corresponding state or authorize automatic resumption.

## Language behavior versus storage guarantees

The following is the baseline table in this TwinCAT manual's section 16.2.12,
not a generic IEC/CODESYS retention table. Check project-specific attributes,
schema compatibility and successful recovery before applying it to a target.

| Event | Ordinary `VAR` | `RETAIN` | `PERSISTENT` |
|---|---|---|---|
| Reset cold | Reinitialized | Retained | Retained |
| Reset origin | Reinitialized | Reinitialized | Reinitialized |
| Download | Reinitialized | Retained | Retained |
| Online Change | Retained | Retained | Retained |

"Retained" does not cover deleted/retyped variables, missing saved data or
failed recovery. Do not infer the result of an incompatible schema change from
this table.

- `RETAIN` requires a suitable power-failure-protected retain memory area,
  such as the documented NovRam arrangement. The retain handler writes the
  relevant retain area at the end of the PLC cycle.
- Persistent data is normally saved during TwinCAT stop/shutdown. Surviving
  sudden power loss therefore needs an appropriate shutdown/UPS or explicit
  save arrangement. Recovery may yield an older saved value, not the last scan.
- `FB_WritePersistentData` is a possible explicit-save mechanism, not a keyword
  guarantee. Verify its target-referenced declaration, usage and completion/error
  handling before adding calls; do not invent its inputs or issue a save every
  cycle by default.
- From Build 4024, `TcInitOnReset` on a persistent variable causes it to
  reinitialize on Reset cold. `TcIgnorePersistent` can prevent restoration
  of a member within a structure. Inspect existing attributes before claiming
  that every member follows the baseline table.

## Recovery needs explicit validity handling

The PLC project Settings tab describes regular `.bootdata` and backup
`.bootdata-old` recovery. If regular saved data is unavailable, recovery can use
the backup. If neither can be loaded, PERSISTENT variables take their declared
initial values or normal defaults.

- Evaluate the documented `BootDataLoaded` and `OldBootData` flags from
  `PlcAppSystemInfo` using the target's actual system-info declarations.
  Do not guess their access path or treat a backup as necessarily current.
- Route missing/backup/invalid data through the project's recovery/status
  convention. Zero or an initial value is not proof of successful recovery.
- Renaming a symbol path or changing its data type can make an old persistent
  snapshot inappropriate. Identify affected consumers and require a deliberate
  migration/reinitialization plan; do not casually rename persistent fields.
- The "Clear Invalid Persistent Data" option ignores the backup described in
  the Settings tab. It is not a data migration or a replacement for a current
  save. Ask the human to confirm its current value when recovery behavior
  depends on it. Explain any required change and ask the human to make and
  confirm it before proceeding with dependent changes. Do not inspect or edit
  project XML as a settings workaround.
- Preserve existing data unless the user requested a reset/migration. Do not
  add a startup assignment that overwrites a recovered value on every restart.

## Declaration constraints

- Use the project's existing persistent/retain organization. Do not replace an
  entire GVL to add one field, or make unrelated variables remanent.
- `AT` cannot be combined with `VAR RETAIN` or `VAR PERSISTENT`.
- A function-local `RETAIN` or `PERSISTENT` declaration does not provide
  persistence. Choose storage in an appropriate longer-lived object.
- Do not persist pointers or other process-local address/handle values as a
  recovery mechanism. Addresses may change after download; store logical data
  and reacquire runtime resources through a validated initialization path.
- Do not make an entire FB instance PERSISTENT merely to retain one value.
  That also stores internal state, potentially including ADS state and addresses.
  Persist the intended logical data separately and restore it through the FB's
  supported interface; do not rewrite unrelated existing storage automatically.

For a new `/plc/<project>/<plc>/GVL_PersistentStats.st`, this is the complete
virtual GVL source. Its name comes from the path; it needs no `GVL` header.
This declares storage intent only; it does not implement saving or recovery
status and must not be presented as a complete durability solution.

```iecst
VAR_GLOBAL PERSISTENT
    nCompletedBatches : UDINT := 0;
END_VAR
```

## Verification and sources

Inspect default values, all reset/startup writers, recovery flags, storage
prerequisites and schema changes. Specify expected results for controlled
restart, unavailable snapshot, backup recovery and each requested reset case.
Compile only as permitted by the active write mode. Do not test by resetting,
downloading, cycling power or changing runtime settings on a connected machine.
Report target recovery behavior as unverified unless independently established
in an approved test environment.

Curated from TE1000, *TwinCAT 3 | PLC*, sections 7.18 "Data persistence",
16.2.12 "Remanent Variables - PERSISTENT, RETAIN", 16.8.2.52 "TcIgnorePersistent",
16.8.2.53 "TcInitOnReset", 18.3.4.4 "Use of function blocks", and 17.4.5.2 "Settings tab", especially "Backup of
persistent data". Use `search_docs` / `read_section` for these sections and
target-scoped library lookup for any explicit-save API.
