---
type: module
path: "@root/test-fixtures/dbstream/Std/Net.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, database, network]
aliases: [Db Stream Fake Network]
---

# Db Stream Fake Network

## Purpose and interface

Fake network for the streaming fixture. The server holds a table of seven rows with one text column named `n`. The
`State` record holds pending bytes, the kinds of each batch, the next row to send, and whether the connection is
closed. `send` answers parse, bind, describe and execute messages. An execute message carries a row limit, and the
server sends up to that many rows, then a portal-suspended message if rows remain or a command tag when the table
is exhausted. A statement named `fail` is refused and skips to the next sync. `description` returns the column
layout and `row` encodes one row.

## Grill Log

- **Q:** Why does execute answer with a suspension and not all rows? **A:** A streaming client asks for a limited
  number of rows at a time, and the suspension tells it the portal still has rows left.

## Referenced by

dbstream/Main
