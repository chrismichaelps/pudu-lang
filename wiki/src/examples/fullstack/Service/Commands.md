---
type: module
path: "@root/examples/fullstack/Service/Commands.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Db]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, fullstack, service]
aliases: [Service Commands]
---

# Service Commands

## Purpose and interface

Write side of the task-board example. It defines the `Command` sum (`Add`, `Complete`, `Reopen`, `Remove`) and
the `Outcome` sum (`Applied`, `Rejected`, `Missing`, `Broke`), and exports `apply`. Adding trims the title,
refuses an empty one with "a task needs a title" and a title over 200 characters with a length message, then
delegates to `Db.Tasks`. Complete, reopen and remove return `Missing` when no task has the identifier. Storage
failures become `Broke`.

## Grill Log

- **Q:** Why are the command and query types separate? **A:** A command can be refused for a reason the caller
  caused. A query cannot. Sharing one type would make query readers handle refusals that a query never produces.
- **Q:** Why is `Rejected` distinct from `Missing`? **A:** The API answers a caller mistake as 400 and an
  absent task as 404, so the two must not share a constructor.

## Referenced by

[[Api Tasks]] · [[Web Tasks]] · [[Db Tasks]]
