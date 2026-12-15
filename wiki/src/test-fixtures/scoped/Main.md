---
type: module
path: "@root/test-fixtures/scoped/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/SEMANTICS]]"
tags: [module, fixture, scoping]
aliases: [Scoped Main]
grammar: "[[grammar/pudu]]"
---

# Scoped Main

## Purpose and interface

Executable fixture for module-scoped name resolution. It declares its own export `pick` and imports `Own.Helper` as `H`. The fixture asserts that a call to `H.useOwn()` reaches the helper declared in `Own.Helper` rather than this module's `pick`, that the local `pick` answers for this module, and that a method on `H.Held` and a call through the generic bound `H.throughBound` both resolve inside the module that wrote them. `main` returns the count of checks that held, which is four.

## Grill Log

- **Q:** Why does this module declare a `pick` with the same name as a private helper in `Own.Helper`? **A:** A module must call the function it declared. Sharing a name across modules must not let one module's export replace another module's private helper.

## Referenced by

[[00-INDEX]]
