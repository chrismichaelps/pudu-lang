---
type: module
path: "@root/test-fixtures/stdlib/UsesSetAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Set All]
---

# Uses Set All

## Purpose and interface

Every export of `Std.Set`, checked against a stated answer.

Members come back in order, so a whole set is compared as its array rather than by asking after each member. The empty set is asked the same questions as a full one: an empty set is a subset of everything and disjoint from everything, and those are the answers most easily got wrong.

Imports:

- `import Std.Option as Option`
- `import Std.Set as Set`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** Building. Members are ordered and duplicates collapse.

## Referenced by

[[Std Option]] · [[Std Set]]
