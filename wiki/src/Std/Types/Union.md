---
type: module
path: "@root/lib/Std/Types/Union.pudu"
fidelity: Active
domain: "[[Pudu Standard Library]]"
subsystem: "[[Std]]"
grammar: "[[grammar/pudu]]"
depth_score: 0.76
depth_status: DEEP
tags: [module, std, types, template]
aliases: [Std Types Union]
---

# Std Types Union

## Purpose

Compile-time templates for Pudu tagged sums, `Option`, `Result`, `Task`, and `Never` recovery (`NonNullable`, `Nullable`, `PartialSum`, `UnwrapOption`, `UnwrapResult`, `UnwrapResultErr`, `UnwrapTask`, `FallbackIfNever`).

## Interface

Exports `NonNullable`, `Nullable`, `PartialSum`, `UnwrapOption`, `UnwrapResult`, `UnwrapResultErr`, `UnwrapTask`, `FallbackIfNever`, `PickVariants`, `OmitVariants`, `PayloadOf`.

## Governance

- `Nullable` and `PartialSum` are idempotent (never produce `Option[Option[T]]`).
- `UnwrapResult` and `UnwrapOption` accept optional default fallback parameters (`Fallback = Never`).

## Grill Log

- **Q:** How does Pudu model strict discriminated unions? **A:** Pudu tagged sums (`type E = A { ... } | B { ... }`) are strict and disjoint by construction with an explicit discriminant tag; `PartialSum` lifts variant payloads cleanly.

## Referenced by

[[Std Types]] · [[ADR-0034-templates-and-extends]]
