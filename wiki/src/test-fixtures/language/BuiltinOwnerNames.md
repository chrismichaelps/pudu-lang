---
type: module
path: "@root/test-fixtures/language/BuiltinOwnerNames.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language, methods]
aliases: [Builtin Owner Names]
---

# Builtin Owner Names

## Purpose and interface

Executable fixture for method owner resolution when user types share names with built-in types.
It declares `Array`, `Range`, and a `Token` sum, each with its own `length` and `toArray`, and
implements a static `parsed` on the built-in `Int`. `main` counts nine passing checks: the built-in
values keep their own methods, the user types keep theirs, and a record argument to `Int.parsed`
does not change the owner. The returned count is 9 when every check holds.

## Grill Log

- **Q:** Can a record argument decide the owner of a static call on a built-in type? **A:** No. The
  file's comment says the argument is not a receiver, and `Int.parsed(span)` must return 20 from
  the `Range` field alone.

## Referenced by

[[architecture/SEMANTICS]]
