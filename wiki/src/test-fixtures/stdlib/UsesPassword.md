---
type: module
path: "@root/test-fixtures/stdlib/UsesPassword.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Password]
---

# Uses Password

## Purpose and interface

What storing a password promises.

The claim under test is that a stored form proves a password later without holding it, and that it carries the settings it was made with — so raising the work factor does not lock anybody out.

Imports:

- `import Std.App.Password {NoEntropy, Unreadable, UnknownAlgorithm}`
- `import Std.App.Password as Password`
- `import Std.Result as Result`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** The password it was made from proves it; nothing else does.

## Referenced by

[[Std App Password]] · [[Std Result]]
