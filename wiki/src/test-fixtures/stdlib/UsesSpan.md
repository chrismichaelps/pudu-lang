---
type: module
path: "@root/test-fixtures/stdlib/UsesSpan.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Span]
---

# Uses Span

## Purpose and interface

Every narrowing clamps, so out-of-range requests answer a smaller span.

Imports:

- `import Std.Iter {Sequence}`
- `import Std.Span as Span`
- `import Std.Span {Window}`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** Every narrowing clamps, so out-of-range requests answer a smaller span.

## Referenced by

[[Std Iter]] · [[Std Span]]
