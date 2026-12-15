---
type: module
path: "@root/test-fixtures/stdlib/UsesPath.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Path]
---

# Uses Path

## Purpose and interface

What a path promises when it is read rather than looked up. Every check here is written with the separator this machine writes, so the fixture says the same thing on either family of operating system.

Imports:

- `import Std.Option as Option`
- `import Std.Path as Path`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** Joining does not double a separator, and does not add one to nothing.

## Referenced by

[[Std Option]] · [[Std Path]]
