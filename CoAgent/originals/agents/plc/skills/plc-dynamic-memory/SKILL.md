---
name: plc-dynamic-memory
description: "Use when writing or fixing TwinCAT __NEW/__DELETE, enable_dynamic_creation, Tc3_DynamicMemory buffers/managers, allocation failures, resize invalidation, leaks, double frees or ownership transfer across Online Change. Not for ordinary static arrays or a borrowed pointer without allocation."
domains: [plc]
---
# TwinCAT PLC Dynamic-Memory Ownership

## Decide whether allocation is justified

1. Establish the data-size requirement, owning object/task, operation lifetime,
   maximum acceptable memory and cycle cost. Prefer static storage when a
   sensible bound is known; do not replace a small fixed array with a heap.
2. Inspect all existing owners and borrowers before changing allocation,
   resizing or cleanup. Include asynchronous calls still using buffer addresses.
3. Select either an existing library-managed ownership pattern or explicit
   `__NEW`/`__DELETE`. Do not mix allocator/release families or introduce a
   second owner of an existing block.
4. Establish target/build/library support. The cited Tc3_DynamicMemory manual
   lists TwinCAT 3.1.4024.7 as its baseline; verify the referenced library and
   actual platform requirements, not only a remembered API name.

Dynamic allocations consume TwinCAT Router memory. Allocation is computationally
expensive, can fail for lack of a suitably sized block, and can fragment the pool.
Total free bytes do not guarantee that the requested contiguous allocation can
be satisfied. A library wrapper does not make allocation deterministic.
Avoid per-scan allocation/free churn and put costly work in a deliberately
bounded initialization/reconfiguration phase rather than an unbounded retry loop.

## Make the ownership protocol explicit

| Phase | Required invariant |
|---|---|
| Before allocation | Existing ownership is known; counts and capacity arithmetic are valid |
| Allocation failure | No dereference/publication; explicit failure/status reaches the caller |
| Allocation success | One owner retains the original allocation address and actual capacity |
| Borrowing | Borrowers cannot outlive or resize/free the owned block |
| Resize/replacement | Outstanding users are quiescent; addresses/capacities are refreshed after documented success |
| Release | Use the matching allocator and exact allocation type; invalidate every remaining borrowed alias |

Preserve the project's error/status interface. Do not report initialized/ready
on allocation failure, overwrite an owned pointer before freeing/transferring
it, or silently change an oversized request into a smaller allocation.

## Raw operator rules

- `pOwner := __NEW(T)` returns a typed pointer or zero on failure. Check zero
  before access and before passing the address to another API.
- The optional count allocates an array of a standard scalar type. Do not
  assume the same count form creates an array of arbitrary FB/DUT objects.
  For n scalar elements, valid pointer indices are `0..n-1`; retain n.
- Check count-to-byte arithmetic for overflow and account for string terminators.
  A requested character capacity is not necessarily a byte allocation size.
- Project-defined FB/DUT types allocated this way require
  `{attribute 'enable_dynamic_creation'}`. The manual exempts library FB/DUTs
  from that requirement; do not edit vendor types or add the attribute blindly.
- Layout changes to dynamically creatable FB/DUT types are not supported by
  Online Change. Report the resulting deployment requirement rather than
  promising address repair will make such a layout change valid.
- Keep the original allocation pointer unchanged. Use indexed access or a
  separate cursor; do not increment the only pointer and then try to free it.
- Release allocations with `__DELETE` no later than their owner's valid
  lifecycle end. The operator sets its operand to zero, not every alias.
  Null checks on a stale nonzero alias do not detect use-after-free.
- Deleting an FB invokes its `FB_exit`. Release using the exact allocated
  derived type, not an interface or a base-typed pointer: the documented
  base-pointer case can omit the derived cleanup.
- Do not apply `__DELETE` to static storage, a borrowed address or an interior
  pointer. Do not add a second explicit `FB_exit` call around deletion.

## Library-managed buffers and managers

Prefer the project's existing Tc3_DynamicMemory abstraction when it fits.
Verify declarations and error semantics against the target-referenced version;
do not freeze method signatures into a generic wrapper.

- `FB_DynMem_Buffer` manages a buffer's allocation and lifecycle release.
  A successful resize can change its address. Obtain the current address and
  capacity before reuse; old pointers are not updated merely by resizing.
- After buffer deletion, all previously borrowed addresses are invalid and
  must no longer be used. Do not free its storage independently with `__DELETE`.
- Establish whether resize preserves contents and whether new storage is
  initialized. Do not read newly allocated bytes on an unverified assumption.
- `FB_DynMem_Manager` / `FB_DynMem_Manager2` provide allocation accounting.
  The cited manual documents multitask-capable manager instances. That is not
  evidence that arbitrary concurrent access to the returned memory is safe.
  Synchronize ownership and payload accesses separately.
- Automatic cleanup or leak diagnostics at PLC shutdown do not substitute for
  correct release during operation. Handle every documented failed allocation,
  resize and release result.

## Lifecycle and Online Change

Do not allocate in `FB_init` and then unknowingly overwrite the new address
with an old address during instance copying. Do not free in `FB_exit(TRUE)`
and then copy the dangling address to the replacement owner.

Trace first creation, normal release, failed setup, instance-copying change
and removal separately. Decide explicitly whether ownership transfers or the
resource is recreated. A copying exit is not automatically a final destruction;
skipping all cleanup on every copying exit is not a universal solution either.
Keep borrowed users quiescent until the new owner is established.

Build 4026 pointer restoration does not migrate dynamically allocated object
layouts, provide ownership transfer or make stale aliases after deletion valid.
Do not persist heap pointers as a recovery mechanism.

No generic allocation wrapper is supplied: capacity/error policy, borrower
lifetime and lifecycle ownership must be established for the actual task.
Copying a manual snippet without those decisions is not a complete solution.

## Verification and sources

Trace zero/oversized requests, capacity arithmetic, allocation failure, repeated
setup, resize failure/success, outstanding borrowers, cleanup and repeated release.
Check the original owner address and exact deletion type at every release site.
Include memory-pressure and cycle-time evidence only when actually measured in
an approved test setup; a compile cannot establish leak freedom or deterministic
timing. Do not allocate router memory, change runtime configuration or deploy to
a connected PLC merely to test this guidance.

Curated from TE1000, *TwinCAT 3 | PLC*, sections 16.3.11.1 "__NEW",
16.3.11.2 "__DELETE", 16.12 "Methods FB_init, FB_reinit and FB_exit",
and 18.3.6.2 "Dynamic memory"; also *TwinCAT 3 | PLC Library:
Tc3_DynamicMemory*, sections 2 "Introduction", 3.1 "FB_DynMem_Buffer",
3.2 "FB_DynMem_Manager" and 3.3 "FB_DynMem_Manager2".
Use `get_doc_index`, `search_docs` and `read_section` to retrieve available
manuals; URLs and local filesystem access are not required.
