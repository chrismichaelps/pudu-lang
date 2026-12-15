---
type: module
path: "@root/test-fixtures/scoped/Own/Helper.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/SEMANTICS]]"
tags: [module, fixture, scoping]
aliases: [Scoped Own Helper]
grammar: "[[grammar/pudu]]"
---

# Scoped Own Helper

## Purpose and interface

Companion module for the scoped fixture `Main`, declared under the module path `Own.Helper`. It holds a private `pick` that returns its left argument, an exported `useOwn` that calls that private `pick`, and the exported record `Held` with the trait `Choosing`. The `impl Choosing for Held` body calls this module's own `pick`, and the generic `throughBound` reaches `chosen` through the trait bound, as a library would.

## Grill Log

- **Q:** Why does the `chosen` method body in the impl call `pick` through the module that wrote it rather than through the caller's namespace? **A:** An implementation is global so a library can dispatch to a program's own type, but its body belongs to the module that wrote it. A body that read names from the call site would find the caller's `pick`, which takes the same arguments but answers differently.

## Referenced by

[[00-INDEX]]
