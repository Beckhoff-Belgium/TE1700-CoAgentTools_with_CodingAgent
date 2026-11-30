---
name: structured-text-layout
description: "Detailed examples of the /plc virtual Structured Text format: nested and flat property accessors, methods, actions, programs, functions, function blocks, DUTs and GVLs. Use when a concrete source-layout example would help; essential syntax rules remain in the coder instructions."
domains: [plc]
---
# Structured Text Layout Examples

Each example is the complete contents of one virtual `/plc` `.st` file, not
TwinCAT project XML. Do not generate `.TcPOU`, `.TcDUT`, `.TcGVL` or `.plcproj`
XML, and do not wrap source in XML or CDATA. Adapt names and declarations to
the target project. These examples demonstrate layout, not production control
logic. Read existing source first and preserve unrelated code and members.

## 1. Property container with nested Get and Set

Example file: `/plc/<project>/<plc>/FB_Setpoint.st`. This is the nested property
layout rendered from a stored object file. The `PROPERTY` header carries the
name and type. Its `Get` and `Set` children contain the implementations.
The getter assigns to `Value`; the setter reads the assigned `Value`.

```iecst
FUNCTION_BLOCK FB_Setpoint
VAR
    nStoredValue : DINT;
END_VAR

PROPERTY Value : DINT
PROPERTY_GET Get
Value := nStoredValue;
END_PROPERTY
PROPERTY_SET Set
nStoredValue := Value;
END_PROPERTY
END_PROPERTY
END_FUNCTION_BLOCK
```

The three `END_PROPERTY` lines close Get, Set and the property container,
respectively. `END_FUNCTION_BLOCK` closes the parent. Never substitute
`END_GET` or `END_SET`. Add a `VAR` section to an accessor only when it declares
local variables; empty sections are unnecessary. `nStoredValue` belongs to the
function-block instance.

## 2. Read-only property followed by a method

Example file: `/plc/<project>/<plc>/FB_ReadOnlyValue.st`. A read-only property has
only a getter, so it has two `END_PROPERTY` lines: one for Get and one for
the container. `Reset` is a sibling of the property, not a child of Get.
There is no setter that discards writes or pretends to support them.

```iecst
FUNCTION_BLOCK FB_ReadOnlyValue
VAR
    nStoredValue : DINT;
END_VAR

PROPERTY Value : DINT
PROPERTY_GET Get
Value := nStoredValue;
END_PROPERTY
END_PROPERTY

METHOD PUBLIC Reset
nStoredValue := 0;
END_METHOD
END_FUNCTION_BLOCK
```

## 3. Flat property accessors from a live tree

Example file: `/plc/<project>/<plc>/FB_LiveValue.st`. A live-tree read can expose
accessors directly beneath the function block instead of a property container.
Each accessor then carries the property name and type. Each has one closing
`END_PROPERTY`; there is no additional property-container terminator.

```iecst
FUNCTION_BLOCK FB_LiveValue
VAR
    nStoredValue : DINT;
END_VAR

PROPERTY_GET Value : DINT
Value := nStoredValue;
END_PROPERTY

PROPERTY_SET Value : DINT
nStoredValue := Value;
END_PROPERTY
END_FUNCTION_BLOCK
```

Both property layouts are supported. Preserve the layout returned by the file
you read rather than converting it as an unrelated edit. `PROPERTY_GET` and
`PROPERTY_SET` are virtual-source markers, not instructions to generate XML.

## 4. Methods and an action inside a function block

Example file: `/plc/<project>/<plc>/FB_Value.st`. `SetValue` has its own input
declaration, `GetValue` returns a value, and `UpdateStatus` is an action using
the parent's variables. The function-block body calls that action on each
invocation. All members precede `END_FUNCTION_BLOCK`; do not replace the
parent file with a bare method when editing a member.

```iecst
FUNCTION_BLOCK FB_Value
VAR_OUTPUT
    bIsZero : BOOL;
END_VAR
VAR
    nValue : DINT;
END_VAR

UpdateStatus();

METHOD PUBLIC SetValue
VAR_INPUT
    nNewValue : DINT;
END_VAR

nValue := nNewValue;
END_METHOD

METHOD PUBLIC GetValue : DINT
GetValue := nValue;
END_METHOD

ACTION UpdateStatus
bIsZero := nValue = 0;
END_ACTION
END_FUNCTION_BLOCK
```

## 5. Program with local state and a body

Example file: `/plc/<project>/<plc>/MAIN.st`. The declaration ends at `END_VAR`;
the executable body follows it, before `END_PROGRAM`. This increments once
per invocation until the local count reaches 100.

```iecst
PROGRAM MAIN
VAR
    nCount : DINT;
END_VAR

IF nCount < 100 THEN
    nCount := nCount + 1;
END_IF
END_PROGRAM
```

## 6. Function with inputs and a return value

Example file: `/plc/<project>/<plc>/F_Clamp.st`. The return type belongs on the
`FUNCTION` header. Assign to the function name to return a value. This example
assumes `nMinimum <= nMaximum` and needs no external libraries or project types.

```iecst
FUNCTION F_Clamp : DINT
VAR_INPUT
    nValue : DINT;
    nMinimum : DINT;
    nMaximum : DINT;
END_VAR

IF nValue < nMinimum THEN
    F_Clamp := nMinimum;
ELSIF nValue > nMaximum THEN
    F_Clamp := nMaximum;
ELSE
    F_Clamp := nValue;
END_IF
END_FUNCTION
```

## 7. Structure DUT

Example file: `/plc/<project>/<plc>/ST_Status.st`. A DUT is a top-level declaration,
not a member inside a function block. `END_STRUCT` closes the structure and
`END_TYPE` closes the type definition. There is no executable body.

```iecst
TYPE ST_Status :
STRUCT
    bReady : BOOL;
    nErrorId : UDINT;
END_STRUCT
END_TYPE
```

## 8. Enumeration DUT

Example file: `/plc/<project>/<plc>/E_Phase.st`. The enumeration list belongs inside
`TYPE ... END_TYPE`; its closing parenthesis is followed by a semicolon.
Keep it in its own file, separate from a POU that uses the type.

```iecst
TYPE E_Phase :
(
    Idle := 0,
    Running := 1,
    Complete := 2
);
END_TYPE
```

## 9. Global variable list

Example file: `/plc/<project>/<plc>/GVL_Status.st`. The GVL name comes from the file
path; do not invent a `GVL GVL_Status` header. The source begins with
`VAR_GLOBAL` and ends with `END_VAR`, with no program wrapper or body.

```iecst
VAR_GLOBAL
    bReady : BOOL;
    nCompletedCycles : UDINT;
END_VAR
```

## Applying an example

Keep the displayed line breaks; encode them as `\n` in JSON tool arguments.
Use the complete block only for a new file or a deliberate full replacement.
For existing files, prefer a targeted edit that leaves untouched members as they
are; read the file back only when the write's result is unclear. Parser
acceptance and read-back do not prove compilation,
live-project delivery or runtime correctness; report verification according to
the active write mode.