---
type: module
path: "@root/test-fixtures/stdlib/UsesParseAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Parse All]
---

# Uses Parse All

## Purpose and interface

Whether a parser answers a stated value over stated text.

Compared as rendered rather than with equality, because what a parser answers is every shape the module builds — a character, a tuple, an array, an option, nothing at all — and only some of those can be compared directly.

Imports:

- `import Std.Char as Char`
- `import Std.Option as Option`
- `import Std.Result as Result`
- `import Std.Text.Parse as Parse`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** The two ends: a value with no input read, and a refusal with none either.

## Referenced by

[[Std Char]] · [[Std Option]] · [[Std Result]] · [[Std Text Parse]]
