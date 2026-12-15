---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_checksum.c"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
tags: [module, native, vm, checksum]
aliases: [VM Checksum Kernels]
---

# VM Checksum Kernels

## Purpose and interface

Table-driven checksum kernels for the bytecode virtual machine. The algorithms are CRC32 (IEEE),
CRC32 (Castagnoli), CRC64 (ECMA), FNV-1a 32-bit and FNV-1a 64-bit.

The kernel is selected by a numeric kind code from 0 to 4, which matches the checksum kind type of
the evaluator. The enumeration constants `PUDU_CK_CRC32_IEEE` (0) and `PUDU_CK_CRC32_CASTAGNOLI` (1)
are the first two entries.

The entry point is `pudu_vm_checksum_update`, which folds bytes into a running value.

## Grill Log

- **Q:** Why are the algorithms table-driven? **A:** Each table holds the value of every byte
  position, so the inner loop does one lookup and one exclusive-or per byte.
- **Q:** Why a numeric kind code rather than a function pointer? **A:** The code is the same value
  the evaluator's type uses, so a kind passes between them without a mapping.

## Referenced by

[[Backend Runtime]]
