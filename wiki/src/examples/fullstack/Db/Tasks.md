---
type: module
path: "@root/examples/fullstack/Db/Tasks.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Db]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, fullstack, database]
aliases: [Db Tasks]
---

# Db Tasks

## Purpose and interface

Only module in the task-board example that issues SQL. It exports the `Task` and `StoreError` types, `migrate`
(migration 1 creates the `task` table), `all`, `find`, `add`, `setDone` and `remove`. Reads go through one
private `read` function that decodes each row into a `Task`. `add` uses `RETURNING` to answer the row it wrote.
Identifiers cross the boundary as `Int` and are converted to `Int64` for the driver and back.

## Grill Log

- **Q:** Why is `add` answered with `RETURNING` and not a read of the newest row? **A:** Two concurrent adds
  would make the newest row belong to the other request. `RETURNING` answers the row this statement wrote.
- **Q:** Why does every error reduce to one `StoreError` with a message? **A:** Callers above cannot act
  differently on a constraint violation than on a lost connection, so the type does not split them.

## Referenced by

[[Service Commands]] · [[Service Queries]] · [[Main]]
