---
type: module
path: "@root/test-fixtures/derive/Mistake.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, derive, negative]
aliases: [Derive Mistake]
---

# Derive Mistake

## Purpose and interface

Negative fixture for a derive strategy whose method body has the wrong type. `Tag` declares `tag` returning `Str`,
and the record strategy's body returns the integer `1`. The checker must refuse the body.

## Grill Log

- **Q:** Is a strategy body checked against the trait's signature? **A:** Yes. The strategy is expanded into an
  implementation, and that implementation is checked against the declared method type.

## Referenced by

derive/LoopMistake · derive/BadClauses
