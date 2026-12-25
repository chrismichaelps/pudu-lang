---
type: module
path: "@root/src/Pudu/Backend/Runtime/Kernel/Checksum.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Native Checksum Kernels]
---
# Native Checksum Kernels

Export the family's runtime parts and their prerequisites.

CRC-32 (IEEE and Castagnoli), CRC-64 (ECMA) and FNV-1a at 32 and 64 bits, chained from a previous result, with the test for a known algorithm code.

## Grill Log

- **Q:** Why do the checksums avoid lookup tables? **A:** They use bit-at-a-time steps as the interpreter does, so there are no tables to keep in step.

Bit-at-a-time steps, as the interpreter's; no tables to keep in step.

## Referenced by

[[Native Kernel Runtime]] · [[Native Builtin Kernels]] · [[Native Share Counts]]

## Parallel programs (#1292)

The checksum tables are constant data written by the compiler, not built at first use, so no thread can observe a table being filled. See [[Native Share Counts]].
