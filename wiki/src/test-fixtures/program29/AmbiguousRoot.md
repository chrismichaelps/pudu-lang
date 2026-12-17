---
type: module
path: "@root/test-fixtures/program29/AmbiguousRoot.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 Ambiguous Root]
---

# Program29 Ambiguous Root

## Purpose and interface

Importer fixture. Imports `User`, `First`, and `Second` from [[Program29 Ambiguous]] and calls `user.label()` in `label`. Both imported traits supply a candidate for that call.

## Grill Log

- **Q:** Which imports make the call ambiguous? **A:** Importing both `First` and `Second` puts two `label` candidates in scope for the same receiver.

## Referenced by

[[Program29 Ambiguous]]
