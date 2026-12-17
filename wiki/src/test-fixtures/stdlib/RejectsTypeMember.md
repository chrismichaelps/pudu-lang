---
type: module
path: "@root/test-fixtures/stdlib/RejectsTypeMember.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/SEMANTICS]]"
tags: [module, fixture, stdlib, rejection, names]
aliases: [Rejects Type Member]
grammar: "[[grammar/pudu]]"
---

# Rejects Type Member

## Purpose and interface

Refusal fixture for member access on a type name. The functions `builtin`, `prelude`, and `declared` access `missing` on `Int32`, `Sync.cell` on the prelude type, and `missing` on the local `Local` type. The first and third name a member that does not exist, and `Sync.cell(7)` is written as a call on a type. Each is refused as a type-position member.

## Grill Log

- **Q:** Why are a built-in, a prelude, and a declared type all tested with member access? **A:** Member access on a type name is a different position from member access on a value. Testing the three sources of type names checks that the refusal applies in each case.

## Referenced by

[[00-INDEX]]
