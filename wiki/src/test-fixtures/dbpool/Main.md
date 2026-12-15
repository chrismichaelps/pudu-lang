---
type: module
path: "@root/test-fixtures/dbpool/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, database, pool]
aliases: [Db Pool Main]
---

# Db Pool Main

## Purpose and interface

Executable fixture for connection lifetime in the database pool. It uses a fake network from `dbpool/Std/Net`.
`verdicts` checks `Lifetime.verdict` for keep, probe and replace outcomes against a policy, and checks the default
policy values (1800000, 600000, 30000 milliseconds). `probed` checks that an answering connection is probed and
lent, then returned with a stamp. `probeFails` checks that a silent connection is closed and replaced once.
`replaced` checks that an old connection is replaced without a probe, and that a failed replacement is reported
and keeps the place. `kept` checks that a never-expiring policy lends the connection unchanged. Any failure panics.

## Grill Log

- **Q:** Why does a probe that fails reopen the connection rather than report an error? **A:** The pool's job is
  to lend a live connection. A silent one is replaced, and only a failed replacement is reported to the caller.
- **Q:** Why does a failed replacement keep the place in the pool? **A:** The caller hears why the lend failed,
  and a later opening can still fill the slot.

## Referenced by

dbpool/Std/Net
