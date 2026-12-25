---
type: module
path: "@root/src/Pudu/Backend/Runtime/Kernel/Buffer.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Native Buffer Kernels]
---
# Native Buffer Kernels

Export the family's runtime parts and their prerequisites.

The fourteen buffer primitives as `Pudu.Runtime.Buffer` answers them: allocation, fixed-width little-endian reads and writes, fill, compare, copy and the word scan. A write answers a new buffer; the operand is never changed.

## Grill Log

- **Q:** Why are the bounds checks separate tests? **A:** So lowering can build the Option. Writing in place is rejected because another holder of the bytes would see the change.

Bounds are separate tests so lowering builds the Option. Rejected: writing in place, which another holder of the bytes would see.
- **Q:** Why are the parts' lengths summed before any copy? **A:** The run is allocated once at its final size, so each part is copied once into it. The `bytes_join` and `bytes_xor` kernels follow the same pattern. (2026-12-25, refs #1365).

## Referenced by

[[Native Kernel Runtime]] · [[Native Builtin Kernels]]
