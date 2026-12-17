---
type: module
path: "@root/test-fixtures/foreignqualified/Other.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, foreign, qualified]
aliases: [Foreign Qualified Other]
grammar: "[[grammar/pudu]]"
---

# Foreign Qualified Other

## Purpose and interface

Fixture module that exports an opaque foreign type `Box` from a `foreign "c"` block and declares no
functions. It is the source of the qualified name `Other.Box` used by [[Foreign Qualified Root]].

## Grill Log

- **Q:** Why does this module export only a type and no functions? **A:** The fixture isolates a
  foreign type so that a qualified reference to it from another module can be checked on its own.

## Referenced by

[[Foreign Qualified Root]] · [[Testing]]
