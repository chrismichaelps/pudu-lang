---
type: module
path: "@root/examples/db/postgres.sql"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Db]]"
tags: [module, example, database, sql]
aliases: [Postgres Order Book]
---

# Postgres Order Book

## Purpose and interface

PostgreSQL script that creates the order-book tables and seed rows used by the database examples. It drops
and recreates `regions`, `customers`, `categories`, `products`, `orders` and `order_lines`, adds two indexes
for the joins the examples run, and inserts the same seed data as `schema.sql`. Postgres-specific types are
used: `NUMERIC(12, 2)` for prices with a non-negative check, `DATE` for order dates, and a `CHECK` on order
status. The script is for a database that owns its schema. `Orders.pudu` applies `schema.sql` itself
instead.

## Grill Log

- **Q:** Why is price a `NUMERIC` and not a float? **A:** A float cannot hold `0.10`, and a total off by a
  hundredth is the failure the column exists to prevent.
- **Q:** Why is the customer email nullable? **A:** A customer with no email is the case that separates a
  driver that carries absence from one that returns empty text.

## Referenced by

examples/README · schema.sql · [[Orders]]
