---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_value.h"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
tags: [module, native, vm, values]
aliases: [VM Value Header]
---

# VM Value Header

## Purpose and interface

The tagged register value of the bytecode virtual machine. A value is 16 bytes: a kind tag and a
payload. The header declares the kinds and a factory of constructors, one per kind, such as
`pudu_val_int`, `pudu_val_float`, `pudu_val_bool`, `pudu_val_str` and `pudu_val_unit`.

The kinds are unit, boolean, integer, float, string, bytes, array, and the aggregate kinds that
follow them. The factory is the only way to build a value, so the tag and the payload always agree.

The header depends only on the instruction set header.

## Grill Log

- **Q:** Why a fixed 16-byte value? **A:** Every register is the same size, so a register file is
  an array of values with no per-value allocation.
- **Q:** Why build values only through the factory? **A:** A constructor sets the tag and the payload
  together, so a value with a mismatched tag cannot be made.

## Referenced by

[[Backend Runtime]]
