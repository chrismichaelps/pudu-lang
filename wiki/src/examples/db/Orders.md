---
type: module
path: "@root/examples/db/Orders.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Db]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, database]
aliases: [Orders]
---

# Orders

## Purpose and interface

Example program that runs an order-book workload through `Std.Db.Driver`. It connects to the backend named by
`PUDU_DB_URL`, and falls back to a SQLite file at `examples/db/orders.db` when that variable is unset. The
program applies `schema.sql`, then runs a fixed set of queries and transactions. Each result is compared with
a value worked out by hand. Covered shapes: a three-table join with a grouped sum, a left join whose right
side is missing (NULL, not zero), NULL columns, a value passed beside the statement, a hostile value that must
match nothing, and a transaction that is rolled back on failure and one that is kept. The program prints
only the scheme of the URL, so a password is never printed.

## Grill Log

- **Q:** Why print only the URL scheme? **A:** `describe` returns `sqlite` or `postgresql`, so a password in
  the connection string does not reach the log.
- **Q:** Why are amounts compared as decimals? **A:** PostgreSQL returns `NUMERIC` as text and SQLite returns
  integers, and `84` and `84.00` are the same money. `isAmount` parses both sides with `Std.Decimal`.
- **Q:** Why is the placeholder chosen from the driver? **A:** `styleOf` reads the dialect from the driver
  because a `Client` does not carry it. Hand-written `$1` or `?` works on only one backend.

## Referenced by

examples/README · [[Orm]] · [[Reports]] · postgres.sql · schema.sql
