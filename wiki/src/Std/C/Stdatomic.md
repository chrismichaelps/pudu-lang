---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/C/Stdatomic.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, c, atomic, concurrency]
aliases: [Std C Stdatomic]
---

# Std C Stdatomic

## Purpose and interface

Atomic 64-bit operations on native memory, following the C11 `<stdatomic.h>` model.

- Memory orders as constants: `ORDER_RELAXED` (0), `ORDER_ACQUIRE` (1), `ORDER_RELEASE` (2),
  `ORDER_ACQ_REL` (3), `ORDER_SEQ_CST` (4).
- `type CasResult = { exchanged: Bool, actual: Int }`.
- `loadI64`, `storeI64`, `exchangeI64`, `fetchAddI64`, `fetchSubI64`, `fetchAndI64`, `fetchOrI64`,
  `fetchXorI64`, `compareExchangeI64`, and `threadFence(order)`.

Every operation checks that the pointer is non-null and 8-byte aligned and answers `InvalidArg`
otherwise.

## Grill Log

- **Q:** Why is the alignment checked in Pudu rather than left to the native call?
  **A:** A misaligned 64-bit atomic is undefined behaviour in C. Each operation refuses it before the
  foreign call, so the failure is a returned error.
- **Q:** Why are the orders integers rather than an enumeration?
  **A:** The values are passed straight through to the native layer, which takes the C enumeration as
  an integer.

## Referenced by

[[Std C]]
