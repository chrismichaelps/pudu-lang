---
type: module
path: "@root/test/Pudu/Compiler/Program/ForeignSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Foreign Program Tests]
---

# Foreign Program Tests

Compile and run foreign integration fixtures with the linked C++ test symbols.
Assert the observable results, diagnostic codes, and release counters from the
checked interpreter entry. Exercise loader diagnostics, library calls,
ownership, slot results, record layouts, and borrowed bytes.

## Grill Log

- **Q:** How strict is the nested record fixture? **A:** The exact success count for the nested fixture is asserted, so every original layout check and every new padded crossing must pass.
- **Q:** Are release counters checked? **A:** Yes; the checked interpreter entry is asserted for release counters alongside observable results.

Assert the exact success count for [[Uses Foreign Nested]] so its original
layout checks and the new padded crossings must all pass.

## Referenced by

[[src/_MOC]] · [[Nested Foreign Record Delivery]]
