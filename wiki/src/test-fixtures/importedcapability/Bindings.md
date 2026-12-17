---
type: module
path: "@root/test-fixtures/importedcapability/Bindings.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, foreign, capability]
aliases: [Imported Capability Bindings]
grammar: "[[grammar/pudu]]"
---

# Imported Capability Bindings

## Purpose and interface

Fixture module holding three declarations that carry different restrictions: a foreign function
`measure` bound to the `strlen` symbol, an ordinary function `asserted` marked `unsafe(raw)`, and an
ordinary function `ordinary` with no marking. [[Imported Capability Main]] reaches all three through
several import spellings, and its compile-time body calls `ordinary`.

## Grill Log

- **Q:** Why is an ordinary `unsafe(raw)` function included beside the foreign declaration? **A:** The
  module comment states the rule is about the declaration rather than about being foreign, so a
  marked ordinary function must be held to the same requirement.

## Referenced by

[[Imported Capability Main]] · [[Testing]]
