---
type: module
path: "@root/test-fixtures/language/RejectsUnknownRangeMethod.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language]
aliases: [Rejects Unknown Range Method]
---

# Rejects Unknown Range Method

## Purpose and interface

Rejection fixture for an unknown method on a range. `main` calls `span.middle()` on `1..4`. The set of range methods is closed, so the fixture expects the call to be reported against the range type.

## Grill Log

- **Q:** How is a method name outside the range method set handled? **A:** It is reported against the range rather than dispatched, as the doc comment states, because the range method set is closed.

## Referenced by

[[architecture/SEMANTICS]]
