---
type: module
path: "@root/examples/db/schema.sql"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Db]]"
tags: [module, example, database, sql]
aliases: [Portable Order Book Schema]
---

# Portable Order Book Schema

## Purpose and interface

Portable SQL script for the order-book tables. It is written to the common subset of SQLite and PostgreSQL:
no `SERIAL`, no `AUTOINCREMENT`, and no backend-specific types. Keys are supplied as literals. The script
creates `regions`, `customers`, `categories`, `products`, `orders` and `order_lines` with foreign keys, then
inserts seed rows. `Orders.pudu` executes it on every run, dropping each table first. Seed data includes a
customer with no email, an order that is pending, and one that is cancelled, so status filters have rows to
exclude.

## Grill Log

- **Q:** Why avoid generated keys? **A:** Supplied identifiers let a test that knows its own keys assert on
  exact rows.
- **Q:** Why is `unit_price` a `DECIMAL(12, 2)` and not a float? **A:** A float cannot represent `0.10`, and
  a total that is a hundredth out is the bug the column is meant to prevent.

## Referenced by

examples/README · postgres.sql · [[Orders]]
