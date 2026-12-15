---
type: module
path: "@root/test-fixtures/dbpool/Std/Net.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, database, network]
aliases: [Db Pool Fake Network]
---

# Db Pool Fake Network

## Purpose and interface

Replacement for the `Std.Net` module used by the pool fixture. A connection is a token into a synchronized cell. The
`State` record holds pending bytes, the kinds of messages received, whether the fake server answers, and whether it
is closed. `fake(answering)` creates a connection. `send` records each message kind. For a simple query it answers
when `answering` holds, and otherwise marks the connection closed and returns `Closed`. `receiveWithin` returns
pending bytes. `connectWithin` always fails, since opening is outside the fixture.

## Grill Log

- **Q:** Why is the fake's answer governed by a flag instead of the message? **A:** The probe fixture needs one
  connection that answers and one that drops, and a flag selects which without changing the protocol replies.

## Referenced by

dbpool/Main
