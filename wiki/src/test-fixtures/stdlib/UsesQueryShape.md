---
type: module
path: "@root/test-fixtures/stdlib/UsesQueryShape.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Query Shape]
---

# Uses Query Shape

## Purpose and interface

What a query written as one value promises.

The claim under test is that the whole of a query is visible at once and still cannot carry a value in its text — and that the clauses come out in the order the language reads them, however the record was written down.

Imports:

- `import Std.Db.Query {BadName, Empty}`
- `import Std.Db.Query as Query`
- `import Std.Db.Query.Shape {ForUpdate, NoLocking, SkipLocked}`
- `import Std.Db.Query.Shape as Shape`
- `import Std.Result as Result`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** The shape a report actually takes, written the way it is thought of: what it reads, what it answers with, what it joins, what it keeps, how it groups, what it orders by, and what it holds.

## Referenced by

[[Std Db Query]] · [[Std Db Query Shape]] · [[Std Result]]
