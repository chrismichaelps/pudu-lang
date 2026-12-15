---
type: module
path: "@root/test-fixtures/lifecycle/BadVersion.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lifecycle]
aliases: [Bad Version]
---

# Bad Version

## Purpose and interface

Refusal fixture for a `@since` annotation whose value is not a release version. The exported `main` carries `@since("next")`, which is a label and not a version number, so the fixture is expected to be refused.

## Grill Log

- **Q:** Must a `@since` value be a release version number? **A:** Yes. The fixture uses the label `next` in that position, which the lifecycle check is expected to reject.

## Referenced by

[[architecture/SEMANTICS]]
