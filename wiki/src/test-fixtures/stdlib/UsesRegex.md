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

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** 1. A literal matches where it appears

## Referenced by

[[Std Option]] · [[Std Regex]]
