---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Arch.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, arch, cpu, bits]
aliases: [Std Arch]
---

# Std Arch

## Purpose and interface

Facts about the processor the program runs on, and bit operations that compile to single
instructions where the target has them.

- `type CpuFeatures` with one Bool per detected extension (`neon`, `armCrc32`, `armAes`,
  `armSha2`, `sse2`, `sse42`, `avx`, `avx2`, `aesNi`, `bmi1`, `bmi2`).
- `archName()`, `pointerWidth()`, `isLittleEndian()`, `cacheLineSize()`, `detectFeatures()`,
  `featureSummary()`.
- `clz`, `ctz`, `popcnt`, `bswap16`, `bswap32`, `bswap64`, `rotl`, `rotr`, `bitReverse`.
- `fenceAcquire`, `fenceRelease`, `fenceSeqCst`, `cpuRelax`.

## Grill Log

- **Q:** Why does the feature set come back as one bit mask from the native layer?
  **A:** The native side answers one `UInt64` of flags, and `detectFeatures` unpacks each bit into a
  named field, so new bits need one line here and no change in the native layer.
- **Q:** What does a fence with the value 3 mean?
  **A:** `fenceSeqCst` passes 3, the sequentially consistent order, and the other two fences pass
  0 and 1 for acquire and release.

## Referenced by

[[Standard Library]]
