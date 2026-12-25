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

## Sole-owner mark

The kind word of a slot carries `PUDU_VAL_SOLE`, the high bit of the word. An array or record slot is marked while nothing
else points at the storage it points at. A register never carries the bit, and the factory builds no value with it set.
Every reader that compares or copies a kind must clear the bit first. Separation of an array or record clears the marks of
its items; see [[pudu-vm-core]].

Resolved 2026-12-25. The mark sits in the slot's own kind word, so a store, a copy and a separation change the one place the
fact is kept. See [[Eval Vm Tagged State]].
