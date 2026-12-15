---
type: module
path: "@root/test-fixtures/stdlib/UsesQuery.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Query]
---

# Uses Query

## Purpose and interface

What a statement builder promises.

The claim under test is that a value cannot become part of what runs, and that the one place a parameter cannot help — a name — is refused rather than quoted.

Imports:

- `import Std.Db.Query {BadName, BadOperator, Empty}`
- `import Std.Db.Query as Query`
- `import Std.Result as Result`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** A value travels beside the statement, never inside it.

## Referenced by

[[Std Db Query]] · [[Std Result]]
