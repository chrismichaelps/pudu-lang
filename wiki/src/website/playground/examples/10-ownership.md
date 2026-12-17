---
type: module
path: "@root/website/playground/examples/10-ownership.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, website, playground, example]
aliases: [Playground Example Ownership]
---

# Playground Example Ownership

## Purpose and interface

Shows that a signature states how a value is used. `describe` takes `&Account` to read it.
`deposit` and `withdraw` take `&mut Account` to change the `mut balance` field. `withdraw` returns
`Result[(), Str]` and refuses a withdrawal larger than the balance without changing the account.

## Grill Log

- **Q:** Why is only `balance` declared `mut` in the record? **A:** The `type Account` declaration
  marks the one field that changes; `owner` stays fixed for the value's lifetime.
- **Q:** Why does `withdraw` check before subtracting? **A:** The early `return Err` leaves the
  account unchanged on refusal, so the next call sees the balance as it was.

## Referenced by

website/playground/examples/09-errors · website/playground/examples/11-traits
