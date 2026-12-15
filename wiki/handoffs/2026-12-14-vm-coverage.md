---
type: handoff
status: ACTIVE
issue: 1212
role: Implementer
aliases: [VM Coverage Handoff]
---

# VM Coverage

Issue 1212 widens the tagged VM so that more `pudu run` regions execute there. The design is in
[[VM-COVERAGE]], and the module pages for the planner layers and the C files are linked from it.

## State

Implementation complete; the probes agree with the evaluator. The focused tests and the gates are pending.

## FMCF role transitions

- Architect: design written in the scratchpad design, mirrored into [[VM-COVERAGE]] and the module pages.
- Implementer (current): owns the files listed below. The C opcode handlers and the map table are in place.

## Owned files

- `packages/pudu/v0.1/cbits/vm/pudu_vm_isa.h`
- `packages/pudu/v0.1/cbits/vm/pudu_vm_value.h`
- `packages/pudu/v0.1/cbits/vm/pudu_vm_core.c`
- `packages/pudu/v0.1/cbits/vm/pudu_vm_jit.c`
- `packages/pudu/v0.1/cbits/vm/pudu_vm_map.h` (new)
- `packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged.hs` and `packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/*.hs` (new modules)
- `packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Loops.hs` (new)
- `packages/pudu/v0.1/src/Pudu/Eval/Loop/Kernel.hs` and `packages/pudu/v0.1/src/Pudu/Eval/Loop.hs`
- `packages/pudu/v0.1/src/Pudu/Eval/Loop/Unboxed.hs`
- `packages/pudu/v0.1/src/Pudu/Eval/Env.hs`
- `packages/pudu/v0.1/src/Pudu/Eval.hs`
- `packages/pudu/v0.1/test/Pudu/Eval/VmCoverageSpec.hs` (new)

## Exact next action

run the focused VM specs, -Werror -O2 build and fmt check, then open the PR to dev

## Not taken in this change

- `Std.MultiMap` (a library record of a map of arrays plus a pair-count map; its boxed path already calls native builtins).
- User-declared enums.
- Strings as map keys.
- The x86_64 JIT for the new opcodes (it declines all of them).

## Referenced by

[[handoffs/_MOC]] · [[VM-COVERAGE]] · [[Eval Vm Tagged]] · [[pudu-vm-core]] · [[pudu-vm-map]]

## 2026-12-15

Added in this pass, refs #1212:

- Plan cache per run ([[Eval Loop Plan Cache]]): tagged plans and planner refusals are kept for the length of
  one run, and a cached plan is reused only after its inlined callees still resolve to the same bodies.
- Tier helpers moved out of the kernel into [[Eval Loop Tier]].
- Range bounds are passed as `#low` and `#high` registers, so one plan serves any bounds.
- Array classification takes the first settled element's kind; `xs = xs.pop()` lowers to `ARRAY_POP`
  (code 67), declined by both JITs.
- A failed JIT compile clears its cache slot's metadata.
- The residency spec's `knownGaps` ([[Eval Vm Residency Tests]]) is the work list: close each gap and remove its entry.

Exact next action: compile whole functions into the tagged VM (call, return, and recursion inside the VM), so
recursive benchmarks stop paying a pack and unpack per loop entry.

The residency known-gap list is down to recursion around a loop; string built in a loop closed with STR_CONCAT
(68).

Functions that call themselves now run whole on the tagged VM, planned by [[Eval Vm Tagged Function]] and tried
by [[Eval Loop Tier]] after the machine-word call engine. The residency known gaps are empty (see
[[Eval Vm Residency Tests]]), and "function ran: tagged vm" counts as a VM run.

Exact next action: let aggregate parameters be written (copy on write) so array-recursive searches such as N-Queens
and Sudoku plan.
