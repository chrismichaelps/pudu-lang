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

A tagged loop engine assigns the hottest integer and boolean registers to integer registers and the
hottest floating point registers to floating point registers. A register gets an integer register only when
an instruction shows it to be an integer, a Bool or a float, because a hardware register holds the payload
word alone. Every other register stays in its slot. A move, element read, element store, field read or field
store of such a register copies the header and the payload together, through `emit_slot_from_item` (slot to
item) and `emit_item_from_slot` (item to slot). A value moved in a loop therefore keeps its length or tag.

The encoders for each instruction are static inline functions grouped by kind.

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
