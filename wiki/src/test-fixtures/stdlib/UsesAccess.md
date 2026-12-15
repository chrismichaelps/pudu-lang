---
type: module
path: "@root/test-fixtures/stdlib/UsesAccess.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, app, access]
aliases: [Uses Access]
grammar: "[[grammar/pudu]]"
---

# Uses Access

## Purpose and interface

Executable fixture for `Std.App.Access`. `main` checks the decision function over anonymous, identified, and role-holding principals, the status each refusal maps to (401 for unidentified, 403 for forbidden, 200 for an open requirement), the combined requirements `HoldingAll`, `HoldingAny`, and `Matching`, a judged requirement, and attribute and role lookups. It then builds routes with `Access.get`, `Access.post`, `Access.put`, `Access.patch`, `Access.query`, and `Access.on`, reads their stated requirements, and dispatches requests through `Access.routing`. Each passing check adds one to the total.

## Grill Log

- **Q:** Why is a route's requirement given in the same call as its handler? **A:** The file comment says a route that decided nothing cannot be written. A requirement given with the handler means that "anyone may do this" and "somebody forgot" cannot produce the same line of source.

## Referenced by

[[00-INDEX]]
