---
type: module
path: "@root/test-fixtures/stdlib/UsesTextAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Text All]
---

# Uses Text All

## Purpose and interface

Every export of `Std.Text`, checked against a stated answer.

Text is counted in characters rather than bytes, so the checks that could tell the two apart use a string carrying a character that is more than one byte. A function that measured or cut by bytes would answer differently here and nowhere else.

Imports:

- `import Std.Char as Char`
- `import Std.Option as Option`
- `import Std.Text as Text`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** Emptiness and blankness are different questions.

## Referenced by

[[Std Char]] · [[Std Option]] · [[Std Text]]
