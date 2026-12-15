---
type: module
path: "@root/test-fixtures/importchain/MethodChain.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, traits, method-chain]
aliases: [Import Chain Method Chain]
grammar: "[[grammar/pudu]]"
---

# Import Chain Method Chain

## Purpose and interface

Fixture for a long trait-method chain across a module boundary. `main` builds a `B` record from
[[Method Chain Lib]] and applies its `add` method in a chain of about thirty links, then returns the
final `n`. The file-level comment records the intent: each link runs the same method from another
module, and the returned count checks the answer as well as the compile time.

## Grill Log

- **Q:** Why use one long chain rather than a loop? **A:** Per the module comment, compiling every
  receiver twice would take exponential time over a chain this long, so the fixture is written to
  catch that regression.

## Referenced by

[[Method Chain Lib]] · [[Testing]]
