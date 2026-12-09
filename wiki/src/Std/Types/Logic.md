---
type: module
path: "@root/lib/Std/Types/Logic.pudu"
fidelity: Active
domain: "[[Pudu Standard Library]]"
subsystem: "[[Std]]"
grammar: "[[grammar/pudu]]"
depth_score: 0.76
depth_status: DEEP
tags: [module, std, types, template]
aliases: [Std Types Logic]
---

# Std Types Logic

## Purpose

Compile-time type-level predicates, structural guards, constrained `infer` extractors, and generic wrappers (`IfExtends`, `HasId`, `SamePair`, `OwnerOf`, `Boxed`, `Envelope`, `Identity`).

## Interface

Exports `IfExtends`, `HasId`, `SamePair`, `OwnerOf`, `Boxed`, `Envelope`, `Identity`.

## Governance

- All guards enforce `mut` invariance and repeated-`infer` consistency.
- No `IsAny` predicate is provided because Pudu has no unsound `any` type.

## Grill Log

- **Q:** Why include `Identity`? **A:** Provides the formal monoid identity element for higher-order template composition (matching `PuduInfinity.lean`).

## Nested parts

- `Envelope[Payload, Meta]` names its nested parts. Its doc comment says which declarations name them, so a program can build an `Envelope` value with the field types it names ([[Expand Template]]).

## Referenced by

[[Std Types]] · [[ADR-0034-templates-and-extends]]
