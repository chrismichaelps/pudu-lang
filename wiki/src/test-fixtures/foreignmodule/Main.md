---
type: module
path: "@root/test-fixtures/foreignmodule/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, foreign, ffi, capability]
aliases: [Foreign Module Main]
grammar: "[[grammar/pudu]]"
---

# Foreign Module Main

## Purpose and interface

Fixture that imports [[Foreign Module Bindings]] and calls its box constructor, reader and delete
function inside `unsafe(foreign)`. `main` returns `1` when the value read back equals `91`, and `0`
otherwise, so the exit status carries the result.

## Grill Log

- **Q:** Why are the foreign calls wrapped in `unsafe(foreign)` rather than called directly? **A:**
  Calls to foreign declarations need the foreign capability, and the block is the only place this
  file grants it.

## Referenced by

[[Foreign Module Bindings]] · [[Testing]]
