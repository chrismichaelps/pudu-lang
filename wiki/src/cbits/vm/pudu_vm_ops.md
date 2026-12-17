---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_ops.h"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
tags: [module, native, vm, operations]
aliases: [VM Operations Header]
---

# VM Operations Header

## Purpose and interface

Bounds-checked aggregate and string operations for the bytecode virtual machine, and the word-wide
byte scanning helpers the escapers and the searches use.

The byte helpers work on 64-bit words:

- `pudu_swar_broadcast` copies one byte into all eight lanes of a word;
- `pudu_swar_has_byte` returns a non-zero value when any lane equals a given byte.

Other helpers in the header check that an index or range lies inside its aggregate before it reads
or writes. The header depends on the instruction set, arena, and value headers.

## Grill Log

- **Q:** Why are the byte scans written on whole words? **A:** One test covers eight bytes, so the
  escapers and searches skip the common case quickly.
- **Q:** Why check bounds in the operations rather than in each engine? **A:** Both engines call the
  same operations, so the check is written once.

## Referenced by

[[Backend Runtime]]
