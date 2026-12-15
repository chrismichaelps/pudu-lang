---
type: module
path: "@root/test-fixtures/stdlib/UsesDb.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, database]
aliases: [Uses Db]
---

# Uses Db

## Purpose and interface

Checks the database client against a server written in this file that speaks the wire protocol. Covers message framing, reading a truncated message as truncated, the absent-value encoding in bind, session connect, simple queries, row access, and a connection to a server that never answers.

## Grill Log

- **Q:** Why check the client against a stub server rather than a installed database? **A:** The client's own behaviour is observable (what it sends, in what order, and how it reads replies), and the result is the same on every machine. Whether a real server agrees with the protocol is outside this fixture.

## Referenced by

[[00-INDEX]]
