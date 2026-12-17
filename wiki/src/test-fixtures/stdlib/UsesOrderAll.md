---
type: module
path: "@root/test-fixtures/stdlib/UsesOrderAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Order All]
---

# Uses Order All

## Purpose and interface

Anything ordered answers whether it comes first, named by the trait rather than by a type, so the trait itself is exercised.

Imports:

- `import Std.Order as Order`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** Whole numbers. The ordering is named so a rename cannot pass unread.

## Referenced by

[[Std Order]]
