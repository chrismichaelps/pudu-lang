---
type: module
path: "@root/test-fixtures/stdlib/UsesOut.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Out]
---

# Uses Out

## Purpose and interface

What a printer promises, checked through `rendered` so every configuration is a value comparison rather than captured output.

The cases are the ones a printer gets wrong: nothing to print, a piece that already spans lines, an indent applied on top of an indent, a separator that itself contains a newline, and an ending that is empty because the line is meant to stay open.

Each check answers 1, so the total names how many held.

Imports:

- `import Std.Out as Out`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** The familiar defaults: a space between pieces, a newline at the end.

## Referenced by

[[Std Out]]
