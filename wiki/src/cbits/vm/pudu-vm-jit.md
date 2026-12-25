---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_jit.c"
fidelity: Active
tags: [module, runtime, performance, vm, native]
aliases: [Pudu VM Jit]
---

# Pudu VM Jit

## Purpose and interface

The ARM64 just-in-time compiler for integer and tagged loops. It translates a region's bytecode into machine
code once and caches the result by content hash. Changed in #1212 to compile the new checked-integer
opcodes and to decline the rest.

## Compiled and declined opcodes

| Opcodes | ARM64 JIT | x86_64 JIT |
|---|---|---|
| CHECK_RANGE (51) | compiled: sign-extend by SXTB, SXTH, or SXTW for the width | declined |
| WRAP (52) | compiled: the same extensions, or LSR by the width for unsigned | declined |
| SHIFT_CHECK (53) | compiled: the count and width checks, then the shift | declined |
| UADD to USHR, MAP_GET to MAP_SIZE (54 to 66) | declined | declined |
| BYTES_AT (70) | compiled: unsigned index check, then an indexed byte load | declined |
| VARIANT_EQ (71) | compiled: tag and payload word compared, then a conditional set | declined |

A region that contains a declined opcode is not compiled. It runs in the computed-goto engine in
[[pudu-vm-core]]. Declining is per region, so a loop that uses only compiled opcodes still runs compiled.

The x86_64 path in `pudu_vm_jit_x64.h` declines every new opcode, so those regions run in the engine on
that target.

## Compiled modes (#1325)

Compiled code has three modes:

| Mode | Count | Stop word |
|---|---|---|
| no bound | none | not read |
| counted | back edges and calls count against `limit` | not read |
| watched | optional | `running` is read at each back edge and call |

A watched run ends when its `running` word reads 0, and the run then reports fault 7. The mode is part of the
cache key, so code compiled for one mode is never reused for another. The x86_64 entry in [[pudu_vm_jit_x64]]
follows the same modes for the integer loops it compiles.

## Invariants

- A compiled region produces the same faults, with the same instruction records, as the engine.
- The mode is part of the code cache key, so code compiled for one mode is never run in another.
- The code cache is keyed by a content hash of the region, so a region with a new opcode never reuses code
  compiled for an older one.
- A declined region runs entirely in the engine, so the engine starts from the region's first instruction.
- A register move whose source or destination lives in the frame copies the whole 16-byte slot, header
  included. An `Option` keeps its tag across a move; copying only the payload would turn `Some` into `None`.

## Dependencies and consumers

Includes [[pudu-vm-isa]], [[pudu-vm-value]], and [[pudu-vm-core]]. Called by the tagged engine.

## Resolved Grill Log

Resolved 2026-12-14, refs #1212. Design rule: a region with an opcode the JIT does not compile declines as
a whole, so the engine remains the fallback for every new opcode outside the three listed above.

## Referenced by

[[cbits/_MOC]] · [[pudu-vm-core]] · [[Eval Vm Tagged]] · [[VM-COVERAGE]]

## Failed compiles clear the slot (#1212)

A compile that fails after it has begun writing a cache slot clears that slot's metadata: the hash is set to 0
and the length to 0. The hash function never yields 0, so no later lookup matches the slot. The code was
already overwritten, so its old owner would otherwise run mixed code. `ARRAY_POP` is declined by both JIT
backends, like `ARRAY_PUSH`, and runs in the tagged interpreter. See [[Eval Vm Tagged Isa]].
