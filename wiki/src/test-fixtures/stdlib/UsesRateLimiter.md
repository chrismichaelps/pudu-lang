---
type: module
path: "@root/test-fixtures/stdlib/UsesRateLimiter.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Rate Limiter]
---

# Uses Rate Limiter

## Purpose and interface

Executable fixture for the UsesRateLimiter surface of the standard library.

Imports:

- `import Std.RateLimiter as RateLimiter`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** 1. Creation initializes full burst capacity

## Referenced by

[[Std RateLimiter]]
