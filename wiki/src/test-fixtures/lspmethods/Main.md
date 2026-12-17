---
type: module
path: "@root/test-fixtures/lspmethods/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Methods Main]
---

# LSP Methods Main

## Purpose and interface

Language server fixture for method resolution. `Main` declares trait `Sized` with a default `size` and a required `named`, a record `Box` implementing it, and four call sites: a method on a local `Box`, `wrongMethod` on `O.Box`, `size` through a bounded generic, and `size` through a `dynamic` value.

## Grill Log

- **Q:** Where is `wrongMethod` found for a call on `O.Box`? **A:** In `Other`, the module that declares the trait `Wrong` and its implementation for `Box`. `Main` imports `Other` only under the alias `O`.

## Referenced by

[[architecture/SEMANTICS]]
