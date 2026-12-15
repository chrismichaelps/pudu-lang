---
type: module
path: "@root/test-fixtures/stdlib/UsesStructures.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Structures]
---

# Uses Structures

## Purpose and interface

Every check that must hold. `main` answers how many failed, so a passing run exits with nought and a failing one names how much broke.

Imports:

- `import Std.Deque as Deque`
- `import Std.Graph as Graph`
- `import Std.Heap as Heap`
- `import Std.List as List`
- `import Std.NonEmpty as NonEmpty`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** The empty array is the one case that has no answer, and says so.

## Referenced by

[[Std Deque]] · [[Std Graph]] · [[Std Heap]] · [[Std List]] · [[Std NonEmpty]]
