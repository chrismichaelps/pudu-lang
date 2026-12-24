---
type: module
path: "@root/test-fixtures/stdlib/UsesRegex.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Regex]
---

# Uses Regex

## Purpose and interface

Executable fixture for the UsesRegex surface of the standard library.

Imports:

- `import Std.Option as Option`
- `import Std.Regex as Regex`
- `import Std.Regex {TooDeep, UnbalancedParen}`

Cases 34 to 36 cover `Regex.findAll` and `Regex.count`: empty matches advance one character, captures and offsets are reported per match on a non-ASCII subject, and 4,000 matches agree between `findAll` and `count`. Case 37 checks that an escape with no meaning reports the position of its backslash, outside and inside a class. The fixture totals 37 cases.

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** 1. A literal matches where it appears

## Referenced by

[[Std Option]] · [[Std Regex]]
