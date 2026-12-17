---
type: module
path: "@root/test-fixtures/lifecycle/Conflicting.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lifecycle]
aliases: [Conflicting]
---

# Conflicting

## Purpose and interface

Refusal fixture gathering conflicting lifecycle annotations in one file. It places `@unstable` with `@stabilized` on one function, two `@since` annotations on another, a `@use_instead` naming a function, and an unstable record field carrying a stabilized field annotation. Each case is a combination the lifecycle check is expected to report.

## Grill Log

- **Q:** Can one declaration carry both an unstable marker and a stabilized marker? **A:** The fixture places both on `both` and is named for the conflict, so the combination is expected to be refused.

## Referenced by

[[architecture/SEMANTICS]]
