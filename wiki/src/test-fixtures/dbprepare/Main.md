---
type: module
path: "@root/test-fixtures/dbprepare/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, database, prepare]
aliases: [Db Prepare Main]
---

# Db Prepare Main

## Purpose and interface

Executable fixture for named prepared statements. It runs `select $1` on a fresh connection and checks that the first
run parses under the name `pudu_0`. A second run binds that name without parsing. A refused statement `bad` is not
kept, so it is parsed again each time it runs. After 260 distinct statements, the connection keeps 256 prepared
names, and later statements are sent unnamed. Any failed check panics, and success returns 0.

## Grill Log

- **Q:** Why is a refused statement not kept under its name? **A:** The server did not plan it, so a name bound to
  it would refer to nothing. The fixture asserts it is parsed again.
- **Q:** Why cap the prepared names at 256? **A:** A connection cannot hold unbounded server-side statements, so the
  statements past the limit are planned unnamed.

## Referenced by

dbprepare/Std/Net
