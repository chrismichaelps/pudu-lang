---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_jit.c"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
tags: [module, native, vm, jit, arm64]
aliases: [VM ARM64 JIT]
---

# VM ARM64 JIT

## Purpose and interface

The second-tier native compiler for the bytecode virtual machine on 64-bit ARM. It turns bytecode
into machine code in memory, and it is compiled only on macOS and Linux for ARM64. On other targets
the file compiles to nothing.

Features, as the file states them:

- a code cache, local to each thread, keyed by a hash of the bytecode, so code is not emitted or
  flushed again for code that already exists;
- hardware registers for loop registers `v0` to `v15`, mapped to ARM64 `x0` to `x15`; the platform's
  frame pointer and reserved register are left untouched;
- an aligned loop back-edge target;
- fusion of a compare followed by a conditional jump into a native compare and conditional branch;
- a recursive call engine for pure functions with one or two integer arguments, with a
  generation-stamped memo table;
- three modes, no bound, counted, and watched; a watched run reads the `running` word at each back edge and
  call, and the mode is part of the cache key (#1325).

The tagged generator is not in this file. Its instruction code, slot access and register plan are in
[[pudu_vm_jit_tagged]], [[pudu_vm_jit_slots]] and [[pudu_vm_plan]], and the encoders they use are in
[[pudu_vm_a64]]. This file keeps the code buffer, the code cache, the refusal table, the three bound modes and the
untagged generator, and it includes the tagged generator after the buffer is defined.

The entry `pudu_vm_jit_exec_tagged` takes the arena as a sixth argument. On the ARM64 build it places the code
(or finds it in the cache), and it refuses a region only when the planner refuses it. An instruction without
machine code does not refuse the region: the generated code calls the interpreter's step for that instruction
(see [[pudu_vm_core]]). A region that holds CALL, TAILCALL or RET is refused by the planner, so the engine runs
it. On x86_64 the entry forwards to [[pudu_vm_jit_x64]].

## Grill Log

- **Q:** Why is the code cache keyed by a hash of the bytecode? **A:** The same loop can be
  compiled once and reused, which avoids repeating the expensive write and flush of machine code.
- **Q:** Why map only the first sixteen loop registers to hardware registers? **A:** Those are the
  registers the hot loops use; the rest stay in memory.

Resolved 2026-12-24, refs #1325: the code cache key includes the mode. Code compiled to watch the stop word
must not serve a run that has no stop word, and the reverse.

- **Q:** Which registers may be kept in hardware? **A:** Only those an instruction shows to be scalars. Lack
  of evidence means the whole slot is copied, which costs one more load and store and is right for every kind.

Resolved 2026-12-25.

## BYTES_AT and VARIANT_EQ (#1354)

The ARM64 generator compiles both opcodes. BYTES_AT loads the length, compares the index with it as an unsigned
value, and loads the byte through an indexed byte load only when the index is inside; the payload is zero
otherwise. VARIANT_EQ compares the lengths and, when they match, the payload words, and sets the result with a
conditional set. The x86_64 generator declines both, so those regions run in the engine on that target.

## Referenced by

[[Backend Runtime]]

## Lookup before analysis and refused regions (#1363)

- The generated code for a region is looked up in the code cache before the region is analysed. A region whose code is cached runs without a second analysis.
- A region the generator refused is remembered by the hash of its instructions, in a table of 64 entries per thread. A remembered region goes straight to the dispatch loop, so the generator is not asked again for it.

Resolved 2026-12-25, refs #1363.

- **Q:** Why look up the code before analysing the region? **A:** Analysis reads every instruction. A cached region already has its code, so the lookup answers first and the analysis runs only for a region that is new.
- **Q:** Why remember refusals by hash and not by region? **A:** The instructions identify a region the same way the code cache does, so one key serves both tables. A refusal is kept per thread, so no lock is needed to read it.

## Variant part read (opcode 76)

The ARM64 generator emits GET_VARIANT_FIELD with the load GET_FIELD uses, and omits the length comparison. The region's read and write masks count it as a field read, so a register it reads is kept out of the live set. See [[pudu-vm-isa]].

## Tagged generator split (#1416)

Every loop instruction of a tagged region now runs as machine code or as one call into the interpreter's step.
The former generator in this file declined a region that held an instruction it did not compile. The new generator
calls the step for that instruction and carries on, so a region with an array push, a string join or a map read stays
in machine code. The split is by layer:

- [[pudu_vm_a64]] holds the instruction encoders;
- [[pudu_vm_plan]] decides the run kind of each instruction, which hardware register holds each scalar, and the sets of
  words that must be saved or restored around a call;
- [[pudu_vm_jit_slots]] holds the register roles, the exits, the save and load round a call, and the item, field and
  push fast paths;
- [[pudu_vm_jit_tagged]] holds the code of each instruction, the region's entry and exits, and the branch patches.

Resolved 2026-12-26, refs #1416.

- **Q:** Why is the planner's scan the only refusal? **A:** Every opcode but CALL, TAILCALL and RET has a row in the
  planner's table, and the shared step handler has no entry for those three. A region with one of them is refused, and
  every other region is accepted. The source does not record a further reason.
- **Q:** Why does the refusal table in this file still hold 64 entries? **A:** It keys regions by a hash of their
  instructions and holds only the regions the planner refused. The source does not change its size in this commit.

The former generator kept its per-register counts in arrays of 64 entries. The use weight of a register was incremented
without a bound check, so a loop with more than 64 registers wrote past its array. The planner's tables are sized to
1024 registers ([[pudu_vm_plan]]).

