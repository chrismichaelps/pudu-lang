---
type: module
path: "@root/test-fixtures/lifecycle/Replacement.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lifecycle]
aliases: [Replacement]
---

# Replacement

## Purpose and interface

Lifecycle fixture for `@use_instead` targets. `old` names a function that does not exist, `selfish` names itself, `current` names an unstable function, and `experimental` is unstable. `main` calls all four.

## Grill Log

- **Q:** Can a deprecated function name itself as its replacement? **A:** The fixture includes that case in `selfish`, so the self-reference is exercised as a replacement target.

## Referenced by

[[architecture/SEMANTICS]]
