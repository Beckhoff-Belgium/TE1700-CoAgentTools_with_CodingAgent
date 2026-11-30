---
name: plc-oop-design
description: "Use when designing or fixing TwinCAT FB inheritance, interfaces, overrides, ABSTRACT/FINAL members, properties, object copying or polymorphic dispatch. Covers unsupported method overloading and getter side effects. Not for unrelated scalar edits or library signature lookup."
domains: [plc]
---
# TwinCAT PLC Object-Oriented Design

## Establish the contract and compilation unit

1. Read the FB, base types, interfaces and callers in the target PLC. A type in
   another PLC project is not visible merely because both appear under `/plc`.
   Verify any library-defined contract in the target-referenced version.
2. Choose the simplest existing pattern: a function for a value computation,
   an FB for instance state, a method for an instance operation, or an interface
   for substitutable implementations. Prefer composition when only reuse is
   needed; do not introduce inheritance as an unrelated refactor.
3. Inventory state lifetime, visibility, getter effects and resource ownership.
   Ordinary method-local FBs are temporary, not persistent cyclic state.
4. If changing a public contract, find all implementations and callers in that
   compilation unit. Update them together or report unresolved dependencies;
   never leave known incompatible stubs behind.

## Inheritance and interface rules

- An FB can `EXTENDS` one base FB, not several. It can `IMPLEMENTS` several
  interfaces; an interface can extend several interfaces.
- Method overloading is not supported. An override must match the base member's
  name, access modifier, return type and variable interface. Adding a different
  parameter list under the same name is not an overload.
- Preserve `FINAL` restrictions. `PRIVATE` members are not callable/overridable
  by a derived FB; `PROTECTED` allows the inheritance family. `INTERNAL`
  refers to the namespace/library, not a PLC folder. Default PUBLIC is not
  permission to expose formerly encapsulated state.
- An implementation must provide every interface method/property with matching
  signatures. Interface declarations describe contracts, not implementations.
  Editing an interface does not automatically implement new members in all FBs.
  Do not assume IDE-generated stubs are filled in or even created by a file edit.
- `ABSTRACT` is available from TwinCAT 3.1 Build 4024. Abstract FBs cannot be
  instantiated. A concrete derived FB must implement inherited abstract
  methods/properties; otherwise it must remain abstract.
- Preserve required explicit base behavior. A call through a base reference or
  interface can dispatch to a derived implementation; do not assume the runtime
  method merely from the variable's declared base type.
- Lifecycle chaining is a separate contract: base `FB_init` and `FB_exit`
  are automatic in their documented order, while required base `FB_reinit`
  must be called explicitly. Do not copy generic constructor/destructor rules
  from C#/C++ into PLC lifecycle methods.

## Object identity, calls and borrowed state

- Do not use `fbDestination := fbSource` as object sharing or a safe clone.
  It copies FB state, including internal addresses; it is not a resource-aware
  deep copy. Consider the documented `no_assign` attribute when designing a
  noncopyable FB, but do not add it across unrelated existing interfaces.
- Use an interface/reference when identity should be shared, and validate the
  binding and target lifetime. An interface variable is not an owned allocation
  and does not provide garbage collection.
- Invoking a method/property is not a substitute for cyclically servicing the
  FB body. Keep timers, asynchronous operations and required update calls in
  the owning task with their documented call cadence.
- Direct method/property calls can reach FB-level `VAR_IN_OUT` before a body
  call has bound it (warning C0371). Prefer a method's own parameter contract
  or the documented validity handling; do not assume a prior body call.
- Expose supported inputs/outputs, methods or properties rather than reading
  vendor/private implementation variables that may change with a library update.
- Use the supported interface-query mechanisms only after checking their
  documented contract. Do not invent C-style casts between unrelated interfaces,
  FBs and pointers.

## Properties execute code

- Reading/writing a property invokes Get/Set behavior, not necessarily a simple
  field access. Avoid hidden state transitions, blocking work or repeated
  expensive operations in getters. When consistency matters, take a deliberate
  snapshot rather than reading an effectful getter several times.
- `{attribute 'monitoring' := 'call'}` executes Get when its value is displayed.
  Thus online monitoring can trigger getter side effects.
  The `variable` monitoring mode displays a cached access value that can be old.
- Properties cannot declare extra inputs/outputs. A genuinely read-only property
  should have no setter, not a setter that silently discards writes.
- A reference-returning getter must return a live object using `REF=`, never
  the address of an accessor-local temporary.
- Reference-property write behavior changed at Build 4022: with newer builds,
  `:=` writes the referenced value through Get; `REF=` is used to assign the
  reference through Set. Inspect the target version and accessor implementation
  before changing such an assignment.

## Complete virtual-file example

Create these as two separate files in the same target PLC, only if the task
actually needs this contract. The FB stores state but has no cyclic body;
calling GetValue does not require inventing an additional cyclic update.

`I_ValueSource.st`:

```iecst
INTERFACE I_ValueSource
METHOD GetValue : DINT
END_METHOD
END_INTERFACE
```

`FB_CachedValue.st`:

```iecst
FUNCTION_BLOCK FB_CachedValue IMPLEMENTS I_ValueSource
VAR
    nStoredValue : DINT;
END_VAR

METHOD PUBLIC GetValue : DINT
GetValue := nStoredValue;
END_METHOD

METHOD PUBLIC SetValue
VAR_INPUT
    nValue : DINT;
END_VAR

nStoredValue := nValue;
END_METHOD
END_FUNCTION_BLOCK
```

## Verification and sources

Check exact signatures, all implementers/callers, unbound interfaces, dynamic
dispatch, getter effects and copied/borrowed resource lifetimes. Keep the virtual
`/plc` member layout returned by the source tools. Follow staged/live build
rules; parser acceptance or compilation does not prove dispatch, timing or
resource behavior at runtime.

Curated from TE1000, *TwinCAT 3 | PLC*, sections 7.4.4-7.4.6 (methods,
properties and interfaces), 7.20.5-7.20.10 (inheritance, implementation,
dispatch and abstraction), 16.12.5 (derived lifecycle), and 18.3.4.4
"Use of function blocks". Use `search_docs` / `read_section` with those titles.
Examples are original; no web search or developer-local manual path is needed.
