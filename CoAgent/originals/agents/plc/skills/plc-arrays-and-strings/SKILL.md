---
name: plc-arrays-and-strings
description: "Use when writing or fixing TwinCAT ST array bounds, ARRAY[*] parameters, LOWER_BOUND/UPPER_BOUND loops, STRING/WSTRING capacities, truncation, long strings or UTF-8 processing. Not needed for unrelated scalar edits."
domains: [plc]
---
# PLC Arrays and Strings

## Establish the data contract

Read declarations and call sites in the target PLC. For arrays, identify each
dimension's actual lower/upper bound and element type. For strings, establish
encoding, byte/character requirements, destination capacity and parameter
passing mode. Preserve existing interfaces unless the requested change needs
an interface change.

## Arrays: bounds belong to the declaration

- Never assume a zero or one lower bound. An array's upper bound is not its
  element count; count is `upper - lower + 1` for the relevant dimension.
- For fixed arrays, use existing shared bound constants rather than repeating
  magic numbers. For an `ARRAY[*]` parameter, query `LOWER_BOUND` and
  `UPPER_BOUND`; dimension numbering starts at 1.
- Variable-length array parameters are declared in `VAR_IN_OUT` for functions,
  FBs or methods. Only statically declared arrays may be supplied. An array
  allocated with `__NEW` is not a valid actual argument for `ARRAY[*]`.
- For multidimensional arrays, use each dimension's bounds independently.
  Do not treat an array of arrays as an interchangeable declaration.
- Validate external indices before access. If a condition contains the access
  itself, use nested conditions or `AND_THEN`; ordinary `AND` is not a guard.
- Choose an index type that represents both bounds and loop progression.
  Check for overflow at the terminal value of a `FOR` loop, and bound the work
  per PLC cycle. A bounds-correct loop can still exceed the task's cycle budget.
- Inspect accumulator type/range separately from index correctness. Do not
  silently clip an index or discard an out-of-range request without the
  project's explicit status/error behavior.

This complete function accepts static arrays with different bounds. The index
type assumes bounds below the terminal limit of DINT; the sum's numeric range
and acceptable execution time still depend on the caller's data.

```iecst
FUNCTION F_SumSamples : LREAL
VAR_IN_OUT
    aSamples : ARRAY[*] OF LREAL;
END_VAR
VAR
    nIndex : DINT;
    fSum : LREAL;
END_VAR

fSum := 0.0;
FOR nIndex := LOWER_BOUND(aSamples, 1) TO UPPER_BOUND(aSamples, 1) DO
    fSum := fSum + aSamples[nIndex];
END_FOR;
F_SumSamples := fSum;
END_FUNCTION
```

Do not add or replace the project's implicit `CheckBounds` POU as a shortcut
for validating an index in application code.

## Strings: capacity is not always character count

| Type | Capacity and terminator | Encoding considerations |
|---|---|---|
| `STRING(n)` | `n` data bytes plus one zero byte | Latin-1 or UTF-8; plain `STRING` defaults to 80 data bytes |
| `WSTRING(n)` | `n` WORD characters plus one zero WORD | UCS-2 in this reference; plain `WSTRING` defaults to 80 characters |

- In UTF-8 a character can occupy up to four bytes. `STRING(80)` does not
  guarantee room for 80 arbitrary Unicode characters.
- `{attribute 'TcEncoding' := 'UTF-8'}` identifies the variable's encoding for
  monitoring; it is not a transcoder or proof that ordinary byte-oriented
  string functions are UTF-8-aware.
- Use functions explicitly suitable for the encoding. Byte indexing into a
  STRING is not Unicode-character indexing; slicing or truncating bytes can
  split a UTF-8 sequence. WSTRING indexing yields a WORD, not a UTF-8 byte.
- Account for capacity when assigning literals, converting numbers, building
  messages or concatenating. Overlong data can be truncated; do not treat a
  successful assignment as proof that the full value was preserved.
- Do not infer a 255-byte language limit from standard string functions.
  Chapter 18 distinguishes ordinary Tc2_Standard functions from larger-buffer
  Tc2_Utilities variants such as `LEN2`/`CONCAT2`. Verify the target PLC's
  actual library signatures and limits before using any such function.
- For writable `VAR_IN_OUT` strings, match actual/formal capacities where
  possible; a shorter actual buffer may be rejected or be incompatible.
  `VAR_IN_OUT CONSTANT` permits read-only STRING/WSTRING arguments of varying
  lengths, including literals. That does not establish that the selected
  string-processing function handles the full length.
- For pointer-based buffer APIs, pass the documented capacity unit, including
  or excluding the terminator as the verified API requires. `SIZEOF` is storage
  size in bytes, not text length or Unicode-character count.
- Resetting a string does not guarantee erasure of old bytes beyond its new
  terminator. Do not infer secure memory clearing from assigning an empty string.

## Verification and sources

Check an array with negative or nonzero bounds, a single-element array, first
and last indices and invalid-index handling. For strings, check empty input,
exact capacity, over-capacity input, multibyte text and mismatched caller
capacities. Inspect consumers after any capacity/encoding change.
Report which cases were inspected, compiled or executed; follow staged/live
verification rules and do not claim runtime validation from compilation alone.

Curated from TE1000, *TwinCAT 3 | PLC*, sections 16.2.4 "Input/Output Variables -
VAR_IN_OUT, VAR_IN_OUT CONSTANT", 16.5.6 "STRING", 16.5.7 "WSTRING",
16.5.16.3 "Array with variable length", 18.3.5.3 "Arrays" and 18.3.5.7
"Strings". Use `search_docs` / `read_section` for unresolved details and
version requirements. No developer-machine manual path is required at runtime.
