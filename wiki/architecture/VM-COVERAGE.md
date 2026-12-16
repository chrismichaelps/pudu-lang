---
type: architecture
status: ACTIVE
issue: 1212
tags: [architecture, runtime, performance, vm]
aliases: [VM Coverage]
---

# VM Coverage

Issue 1212 widens the tagged register VM so that more `pudu run` regions execute there instead of the
evaluator. It covers fixed-width integers, arrays that grow from empty, records, `Option` with `if let` and
`match`, Int-keyed maps, arena growth, checked shifts, aggregate aliasing, and fallback reasons.

## Gap analysis

| Gap | Where it fails | Workloads |
|---|---|---|
| Only platform signed integers classify | `Tagged.classifyScalar`, literal emission | CallBench (Int64), any UInt or Int32 code |
| An empty array does not classify | `Tagged.classifyValue` returns Nothing for `[]` | Arrays, Iterate |
| Arena fixed at 256 KiB; exhausting it reports "loop exceeded the evaluation step limit" (wrong diagnostic, a real bug) | `executeTaggedRegion`, `faultToEval` code 10 | any push-heavy loop |
| `<<` and `>>` mask the count to 6 bits; the evaluator rejects a negative count or one at or above the width (a real bug) | `emitBinOp`, C `t_shl` and `t_shr` | any shifting loop |
| Record construction has no emission; inlined calls may return only scalars; record assignment is refused; record writeback returns Unit | `emitExpr`, `emitBlock` return, `emitStmtExpr`, `peekTaggedSlot` | Records |
| No `Option` kind: `Some(e)`, `None`, `if let`, `match` | `classifyValue`, `emitExpr`, `emitBlock` | Iterate, Maps |
| No map kind or map operations | `classifyValue`, `emitExpr` | Maps |
| A `let` of an aggregate aliases the register of the name it copies, so a later in-place push or set through one name changes the other (a latent bug) | `emitBlock` declaration case | none measured |
| A failed plan leaves no trace | `Kernel` | all |
| `readsOf` ignores record fields, `if let`, `match` | `Kernel.readsOf` | Records, Iterate, Maps |

## Design summary

- Kinds: `KindInt` carries any classified integer kind from a const table. `KindOption`, `KindMap`, and
  `KindPending` (an element, payload, key, or value not yet seen) are added. `joinKind` replaces equality where
  two kinds must agree. See [[Eval Vm Tagged Kind]].
- Opcodes 51 to 66 are appended, with faults 13 to 15. Widths below 64 bits use one 64-bit operation plus a
  range check; 64-bit unsigned has its own opcodes. See [[Eval Vm Tagged Isa]], [[Eval Vm Tagged Arith]], and
  [[pudu-vm-isa]].
- Values: an `Option` is a VARIANT value; a map is kind 10 over a `pudu_map_t` table in the arena. See
  [[pudu-vm-value]] and [[pudu-vm-map]].
- Arena: starts at 1 MiB and doubles on an out-of-memory fault up to 1 GiB, re-running the region from its
  packed inputs. Past the cap the runner returns `Nothing` and the loop runs in the evaluator. See
  [[Eval Vm Tagged Run]].
- Records, options, and aliasing: records are built in declared field order and never mutated in place;
  arrays and maps are mutated in place only through same-name operations. A `let` of an aggregate shares the
  register and marks it borrowed, so neither name mutates it in place, unless the value is a freshly built
  record. See [[Eval Vm Tagged Aggregate]] and [[Eval Vm Tagged Emit]].
- Branches: `if let` and `match` over Option, Bool, and integers. A `match` is planned only when exhaustive by
  construction. See [[Eval Vm Tagged Branch]].
- Layers: the planner is split into layers 0 to 5, each file under 500 lines. [[Eval Vm Tagged]] is the facade.
  Loop emission lives in [[Eval Vm Tagged Loops]].
- Fallback: `pudu explain` tallies `vm fallback: <reason>`. See [[Eval Vm Tagged Reason]] and [[Eval Loop Kernel]].
- JIT: the ARM64 JIT compiles CHECK_RANGE, WRAP, and SHIFT_CHECK; other new opcodes decline to the engine. See
  [[pudu-vm-jit]] and [[pudu-vm-core]].
- Shifts: `<<` and `>>` are no longer lowered into the unboxed integer VM, because its count must be checked
  and only the tagged VM checks it. A negative count that the unboxed VM used to accept silently produced 0.
  See [[Eval Loop Unboxed]].
- JIT moves: the ARM64 JIT copies the whole slot when it moves a register held in the frame. An `Option`'s tag
  survives a move; previously only the payload was copied, which turned `Some` into `None`. See
  [[pudu-vm-jit]].
- Operand order: evaluation is left to right. A later operand that assigns a name no longer changes an operand
  read before it; the earlier operand is held in a fresh register. See [[Eval Vm Tagged State]].
- Index span: an index read blames the index subexpression's span, as the evaluator does. See [[Eval Loop Kernel]].
- Option constructors: rewritten `::constructor::` paths for `Option` (`Some(e)`, `None`) are recognised, so
  they lower in regions. See [[Eval Vm Tagged Emit]].
- `if let` with an else branch is lowered both as a statement and as a value. See [[Eval Vm Tagged Branch]].

## Reference run

`PUDU_VM=off` keeps every loop on the evaluator. The switch is the `envVm` field of the environment, read in
`runCounted` of [[Evaluator]]. The spec `Pudu.Eval.VmCoverageSpec` runs each program under both settings and
compares the values or the diagnostics.

## Not taken in this change

- `Std.MultiMap`: a library record of a map of arrays plus a pair-count map. Its boxed path already calls native
  builtins.
- User-declared enums.
- Strings as map keys.
- The x86_64 JIT for the new opcodes: it declines all of them.

## Status

The implementation is complete, and the probes agree with the evaluator. The focused tests and the gates
are pending. The next action is recorded in [[handoffs/2026-12-14-vm-coverage]].

## Referenced by

[[architecture/_MOC]] · [[Eval Vm Tagged]] · [[Eval Loop Kernel]] · [[Eval Loop]]
