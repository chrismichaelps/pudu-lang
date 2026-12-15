---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Lifecycle.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, lifecycle, attributes, versioning]
aliases: [Std Lifecycle]
---

# Std Lifecycle

## Purpose and interface

Declares the attributes that record the lifecycle of exported declarations. The file contains only
attribute declarations.

- `since(Str)`: the first release that exports the declaration, as `MAJOR.MINOR.PATCH`.
- `unstable(Str)`: a feature name for a declaration outside the compatibility promise.
- `stabilized(Str)`: the release from which an unstable declaration is stable.
- `deprecated(Str, Str)`: the deprecating release and a note.
- `use_instead(Str)`: the exported path that replaces a deprecated declaration.

## Grill Log

- **Q:** Why are these declared as attributes rather than documented in comments?
  **A:** An attribute is data the compiler can read and check, so a declaration's release and
  deprecation status can be reported by tooling rather than parsed from prose.

## Referenced by

[[Standard Library]]
