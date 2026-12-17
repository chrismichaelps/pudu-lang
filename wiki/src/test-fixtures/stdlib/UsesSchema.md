---
type: module
path: "@root/test-fixtures/stdlib/UsesSchema.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Schema]
---

# Uses Schema

## Purpose and interface

A table, declared once as a module of columns.

This is the shape a program writes, and it is what makes the rest work: the columns are ordinary module members, so an editor offers them without anything having to parse a name to guess what was meant, and naming one that does not exist is refused where it is written.

Imports:

- `import Std.Db.Query as Query`
- `import Std.Db.Schema {AtLeast, Above, Equals, Like}`
- `import Std.Db.Schema as Schema`
- `import Std.Result as Result`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** A column knows where it lives and what it is called.

## Referenced by

[[Std Db Query]] · [[Std Db Schema]] · [[Std Result]]
