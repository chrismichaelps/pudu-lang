---
type: module
path: "@root/test-fixtures/lifecycle/Inherited.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lifecycle]
aliases: [Inherited]
---

# Inherited

## Purpose and interface

Lifecycle fixture for annotations that apply at more than one level. The module carries `@since("0.1.0")` and `@unstable("shapes")`. Members carry their own `@since` and `@deprecated` annotations, including a record field added in a later release and a deprecated variant inside a sum. `main` returns the area of a box less its deprecated surface.

## Grill Log

- **Q:** Do module-level lifecycle annotations apply to the declarations inside the module? **A:** The fixture is named for inheritance and puts both module-level annotations above its members, while the members carry the version values stated on each.

## Referenced by

[[architecture/SEMANTICS]]
