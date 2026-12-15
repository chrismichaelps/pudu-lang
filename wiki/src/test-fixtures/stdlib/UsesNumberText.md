---
type: module
path: "@root/test-fixtures/stdlib/UsesNumberText.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Number Text]
---

# Uses Number Text

## Purpose and interface

That reading a number from text has two meanings, and they are two functions.

Twelve modules each carried their own copy of this and they did not agree: some admitted a leading sign and some could not, because a port and a length are never below nothing. The disagreement was silent. Here the two readings are named, and the difference between them is what these checks pin.

Imports:

- `import Std.Option as Option`
- `import Std.Text as Text`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** A whole number may be below nothing, because a temperature, a balance, and an offset all legitimately are.

## Referenced by

[[Std Option]] · [[Std Text]]
