---
type: module
path: "@root/test-fixtures/dbstream/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, database, stream]
aliases: [Db Stream Main]
---

# Db Stream Main

## Purpose and interface

Executable fixture for row streaming with `Std.Db.Stream`. The fake server holds seven rows. `main` streams
`select n` with a batch size of 3 and checks that the handler sees batches of 3, 3 and 1, that the column name
reaches the handler, that the command tag is `SELECT 7`, and that the portal stays open between batches. A handler
that returns an error stops the stream after its first batch, and the portal is closed. A refused statement fails,
and the connection streams again afterward. A batch size of 0 is refused. Any failed check panics.

## Grill Log

- **Q:** Why is the handler's error returned as the stream's error? **A:** The stream must report the failure the
  caller raised, not a protocol error, so the caller can tell its own stop from a database failure.
- **Q:** Why must a refused statement leave the connection usable? **A:** The check runs a successful stream on the
  same connection afterward, so a failed statement must not strand it.

## Referenced by

dbstream/Std/Net
