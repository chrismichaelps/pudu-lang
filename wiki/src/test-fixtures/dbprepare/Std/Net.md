---
type: module
path: "@root/test-fixtures/dbprepare/Std/Net.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, database, network]
aliases: [Db Prepare Fake Network]
---

# Db Prepare Fake Network

## Purpose and interface

Fake network for the prepared statement fixture. It speaks the extended protocol in batches ending with a sync message.
The `State` record holds the kinds of each batch, the statement name carried by each parse, and whether the connection
is closed. `send` answers each message: parse returns a parse-complete message, except for the statement `bad`, which
returns an error and makes the server skip the rest of the batch up to sync. Bind, describe and execute get their
own replies. `fake()` builds a connection, and `connectWithin` always fails.

## Grill Log

- **Q:** Why does the fake skip messages after a refused parse? **A:** The fixture's behavior mirrors the server
  protocol, which discards the rest of a batch until sync after a failed parse.

## Referenced by

dbprepare/Main
