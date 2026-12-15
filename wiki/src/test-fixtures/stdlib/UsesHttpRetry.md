---
type: module
path: "@root/test-fixtures/stdlib/UsesHttpRetry.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, web]
aliases: [Uses Http Retry]
---

# Uses Http Retry

## Purpose and interface

Checks a retry policy given both a count and a budget through the trait rather than the type, so a helper that adjusts a policy need not name which kind of policy it is. It also checks the bounded number of tries.

## Grill Log

- **Q:** Why go through the trait? **A:** A helper that adjusts a policy need not name its kind.

## Referenced by

[[00-INDEX]]
