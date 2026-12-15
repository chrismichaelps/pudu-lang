---
type: module
path: "@root/test-fixtures/language/DestructureRecords.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language, patterns]
aliases: [Destructure Records]
---

# Destructure Records

## Purpose and interface

Executable fixture for record patterns in `let` and `var` bindings. It covers a field bound to its
own name, a field renamed with `:`, a `..` rest, nested record patterns, a field taken apart by a
tuple or sequence pattern, a wildcard field, an annotated subject, and a shadowed subject. `main`
returns the sum of every bound name.

## Grill Log

- **Q:** Are names bound by a record pattern visible to later statements in the same block? **A:**
  Yes. The file binds `laterUse = x + y` after the destructuring and relies on `x` and `y` from the
  pattern above it, as the comment on the last binding states.

## Referenced by

[[architecture/SEMANTICS]]
