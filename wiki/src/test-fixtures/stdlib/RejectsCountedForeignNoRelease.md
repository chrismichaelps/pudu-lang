---
type: module
path: "@root/test-fixtures/stdlib/RejectsCountedForeignNoRelease.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, rejection]
aliases: [Rejects Counted Foreign No Release]
grammar: "[[grammar/pudu]]"
---

# Rejects Counted Foreign No Release

## Purpose and interface

Refusal fixture for a counted foreign reference with no release. The function `reference` returns `counted Box` and names no `by` clause. The file's comment states that a reference which names nothing to drop it with is a leak the declaration can see.

## Grill Log

- **Q:** Why is a counted reference without a drop refused? **A:** The declaration comment says such a reference is a leak the declaration can see, so the refusal is made where the declaration is written.

## Referenced by

[[00-INDEX]]
