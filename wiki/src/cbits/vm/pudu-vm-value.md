---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_value.h"
fidelity: Active
tags: [module, runtime, performance, vm, native]
aliases: [Pudu VM Value]
---

# Pudu VM Value

## Purpose and interface

The 16-byte tagged value that every register of the VM occupies, and the kind factory that builds one.
The layout is `uint32_t kind`, `uint32_t len`, and an 8-byte payload that is an `int64_t`, a `double`, or a
pointer. Changed in #1212.

## Kinds

| Kind | Payload | Notes |
|---|---|---|
| integer (any classified width) | `int64_t` | the range is checked by the region, not by the kind word |
| Float64 | `double` | |
| Bool | `int64_t` 0 or 1 | |
| Str, Bytes | pointer and `len` | zero-copy UTF-8 slice |
| array | pointer, `len` | elements in the arena |
| record | pointer | owner and declared field order |
| VARIANT (Option) | tag and 64-bit payload | tag 0 is `None`, tag 1 is `Some` |
| MAP (10) | pointer to `pudu_map_t`, `len` the entry count | see [[pudu-vm-map]] |

## Kind factory

The factory builds a value's kind word and `len` for one kind. The interpreters and the JIT create values
through it, so a value's layout is decided in one place.

## Invariants

- A value is 16 bytes, so a register array is a plain array of values.
- A VARIANT payload is always a 64-bit scalar bit pattern.
- `len` is meaningful only for the kinds that use it.

## Dependencies and consumers

Included by [[pudu-vm-core]], [[pudu-vm-jit]], and [[pudu-vm-map]]. Mirrored in the planner by
[[Eval Vm Tagged Pack]].

## Resolved Grill Log

Resolved 2026-12-14, refs #1212. No design Grill Log entry is specific to this file; the layout is the
16-byte slot named in [[Eval Vm Tagged]].

## Referenced by

[[cbits/_MOC]] · [[pudu-vm-core]] · [[Eval Vm Tagged Pack]] · [[VM-COVERAGE]]
