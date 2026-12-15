---
type: module
path: "@root/test-fixtures/importedcapability/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, foreign, capability]
aliases: [Imported Capability Main]
grammar: "[[grammar/pudu]]"
---

# Imported Capability Main

## Purpose and interface

Fixture that imports [[Imported Capability Bindings]] under three spellings (module, alias, and
selected name) and calls each restricted declaration without the capability it requires. The
file-level comment states that each call is refused. A compile-time function `folded` calls the
ordinary `Bindings.ordinary`, which is refused for the same reason a local call would be.

## Grill Log

- **Q:** Why reach the same declaration through several import spellings? **A:** The comment states a
  restriction follows the function rather than the name used to reach it, so every spelling must be
  refused.

## Referenced by

[[Imported Capability Bindings]] · [[Testing]]
