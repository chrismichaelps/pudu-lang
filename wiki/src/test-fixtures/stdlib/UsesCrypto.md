---
type: module
path: "@root/test-fixtures/stdlib/UsesCrypto.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, crypto, random]
aliases: [Uses Crypto]
grammar: "[[grammar/pudu]]"
---

# Uses Crypto

## Purpose and interface

Executable fixture for `Std.Crypto` and `Std.Random`. It compares SHA-256 hex digests of `"abc"`, the empty string, and a text with a non-ASCII letter against published values; checks text and digest comparison for equal and unequal inputs for equal and unequal inputs; and checks that the same seed gives the same random value, that a shuffle keeps five elements, and that a generated identifier has the requested length. `main` returns the number of checks that held.

## Grill Log

- **Q:** Why is the seeded random check run twice with the same seed? **A:** The check compares two draws from a seed of 42. Equal results show the generator is deterministic for a seed, which is what makes the seeded draw usable in tests.

## Referenced by

[[00-INDEX]]
