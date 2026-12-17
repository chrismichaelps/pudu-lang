---
type: module
path: "@root/test-fixtures/lifecycle/OutOfOrder.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lifecycle]
aliases: [Out Of Order]
---

# Out Of Order

## Purpose and interface

Refusal fixture for lifecycle versions that run backwards. A type introduced in `0.1.4` has a field introduced in `0.1.2`, and a function introduced in `0.1.4` is deprecated in `0.1.2`. The function `same` is stabilized in the release it was introduced, which is the valid counterpart.

## Grill Log

- **Q:** Can a replacement version precede the version the item was introduced? **A:** No. The fixture pairs the introduction and deprecation versions in the wrong order and is expected to be refused for it.

## Referenced by

[[architecture/SEMANTICS]]
