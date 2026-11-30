---
name: st-expression-semantics
description: "Use when writing or fixing TwinCAT ST pointer/reference guards, AND_THEN/OR_ELSE conditions, arithmetic overflow, narrowing conversions or target-dependent expression results. Not needed for unrelated edits or ordinary basic timer/trigger calls."
domains: [plc]
---
# TwinCAT ST Expression Semantics

## Before changing an expression

1. Read the expression and declarations in the target PLC. Establish operand
   types, destination type, possible input range and any calls with side effects.
2. Identify whether the problem is evaluation order, numeric range or both.
   Establish target architecture/compiler details if the result depends on them;
   do not assume the development PC is the PLC target.
3. Preserve intended behavior outside the requested fix. Do not silently clamp,
   wrap, discard an operation or substitute zero on an invalid input. Use the
   project's error/status convention; clarify missing application policy.

## Guard evaluation explicitly

- `AND` and `OR` evaluate all operands. They do not protect a dereference,
  division or array access merely because a preceding condition rejects it.
- `AND_THEN` stops evaluating when an operand is FALSE. `OR_ELSE` stops when
  an operand is TRUE. These are TwinCAT ST extensions for BOOL/BIT operands,
  not replacements for bitwise operations on WORD/DWORD values.
- Put the validity/range test before the guarded expression. Use parentheses
  to make the intended grouping explicit.
- For references, test `__ISVALIDREF(refValue)`; `refValue <> 0` compares the
  referenced value, not whether the reference is bound.
- Short-circuiting changes which calls execute. Do not put a cyclic FB call or
  required update behind a condition unless skipping it is intentional. When
  changing `AND` to `AND_THEN`, inspect the skipped operands for side effects.

This complete example guards the read; FALSE means no matching value was found,
including an unassigned input pointer. A nonzero address alone does not prove
the pointed-to object is still alive or has the correct type.

```iecst
FUNCTION F_MatchesValue : BOOL
VAR_INPUT
    pValue : POINTER TO DINT;
    nExpected : DINT;
END_VAR

F_MatchesValue := (pValue <> 0) AND_THEN (pValue^ = nExpected);
END_FUNCTION
```

Use the same ordering for array bounds before indexing and nonzero divisors
before division. A guard does not synchronize data shared between tasks.

## Make numeric intent explicit

- TwinCAT uses native-width intermediate arithmetic: at least 32 bits on
  x86/Arm and 64 bits on x64 in the manual's examples. Do not infer the
  intermediate width or wrap behavior from an operand's declared width.
- Assignment to a wider destination does not retroactively widen an earlier
  operation. If a wider calculation is needed, explicitly convert operands
  before arithmetic and verify that the wider result itself fits.
- Assignment or conversion to a smaller integer type can discard information.
  Do not depend on accidental truncation for application behavior.
- If intentional fixed-width truncation is required, make it explicit and
  test it on the target. For example, with `wValue : WORD` equal to 65535,
  `(wValue + 1) = 0` is FALSE in the manual's example, while
  `TO_WORD(wValue + 1) = 0` is TRUE. This does not justify arbitrary
  out-of-range conversions, especially floating point to integer.
- Before a narrowing or signed-to-unsigned conversion, validate the value
  range. Out-of-range conversion results can be platform-dependent or cause
  an exception; do not assume saturation or modulo behavior.
- Floating-point results and borderline rounding can vary with hardware.
  Do not equate conversion with truncation or promise identical boundary
  rounding across targets without evidence.
- For division, inspect both the divisor and representability of the result.
  A nonzero divisor alone does not establish that the operation is in range.

## Verification

Check zero/nonzero guard paths, minimum/maximum values, just-outside-range
inputs and any side-effecting calls. For arithmetic, check intermediate as well
as assigned results. Distinguish source inspection, compilation and execution
on the actual target; never claim that a build proves runtime numeric behavior.
Follow the active staged/live write mode when choosing compilation.

## Sources and scope

Curated from TE1000, *TwinCAT 3 | PLC*, sections 16.3 "Operators",
16.3.6.2 "AND_THEN", 16.3.6.5 "OR_ELSE", 16.3.9 "Type conversion operators",
and 18.3.6.1 "General". Examples above are original, not copied manual snippets.
Use `search_docs` / `read_section` with these titles for unresolved details.
These are language rules, not authority to change project style or library APIs.
