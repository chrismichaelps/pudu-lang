---
type: module
path: "@root/test-fixtures/derive/ShowChars.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, derive, show]
aliases: [Derive Show Chars]
---

# Derive Show Chars

## Purpose and interface

Executable fixture for the `Show` derive over character fields. The record `Marks` has `Char` fields holding a single
quote, a double quote and a newline, and a `Str` field holding `it's`. `main` returns `show()` of a `Marks` value.
The derived output must escape the characters in the form the `Show` implementation expects.

## Grill Log

- **Q:** Why include the quote characters and a newline? **A:** Escaping is where a derived display is most likely
  to be wrong, so the fixture uses characters that need escaping in each position.

## Referenced by

derive/ExpandLocal
