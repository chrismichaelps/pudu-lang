---
type: module
path: "@root/test-fixtures/importchain/MethodChain/Lib.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, traits, method-chain]
aliases: [Method Chain Lib]
grammar: "[[grammar/pudu]]"
---

# Method Chain Lib

## Purpose and interface

Library side of the method chain fixture. It exports the record `B` with one field `n`, the trait
`Op` with a method `add(self: &Self, value: Int) -> Self`, and an implementation of `Op` for `B` that
returns a new `B` with `n` increased by `value`. [[Import Chain Method Chain]] calls it repeatedly.

## Grill Log

- **Q:** Why does `add` return `Self` rather than mutating the receiver? **A:** Each call produces a
  new `B`, which lets the caller chain calls as a single expression.

## Referenced by

[[Import Chain Method Chain]] · [[Testing]]
