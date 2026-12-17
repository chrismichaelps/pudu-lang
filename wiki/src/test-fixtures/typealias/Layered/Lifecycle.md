---
type: module
path: "@root/test-fixtures/typealias/Layered/Lifecycle.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, typealias, record]
aliases: [Layered Lifecycle]
---

# Layered Lifecycle

## Purpose and interface

Declaration side of the alias fixture [[Layered]]. It declares the record type `Stage` with one `name` field
and exports `create(name)`, which builds a `Stage`.

This module is the real declaration. Other modules may re-export `Stage` under the same bare name, and this
module must keep reading `Stage` as the record it declares.

## Grill Log

- **Q:** Why keep the declaration in its own module? **A:** The fixture needs one module that owns the
  record and a separate module that re-exports it, so that a name clash between the two can be observed.

## Referenced by

[[Layered]] · [[Root]]
