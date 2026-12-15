---
type: module
path: "@root/test-fixtures/stdlib/UsesHealth.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, web]
aliases: [Uses Health]
---

# Uses Health

## Purpose and interface

Checks the health module: the two questions an outside process asks, reachability of the database and warmth of the cache, are kept apart by the types, and an aggregate is as healthy as its unhealthiest part.

## Grill Log

- **Q:** What does an aggregate report? **A:** The least healthy of its parts, so one failing part is never hidden by the others.

## Referenced by

[[00-INDEX]]
