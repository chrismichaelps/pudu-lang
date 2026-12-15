---
type: module
path: "@root/test-fixtures/program29/TraitSource.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 Trait Source]
---

# Program29 Trait Source

## Purpose and interface

Provider fixture. Exports the trait `Label`, whose `label` method has the default body `"foreign"`. It is the trait that [[Program29 Foreign Default]] and [[Program29 Foreign Target]] use from another module.

## Grill Log

- **Q:** Why does the trait carry a default body? **A:** The default is the value the foreign-default case must reach, so the fixture can tell it apart from any impl body.

## Referenced by

[[Program29 Foreign Default]] · [[Program29 Foreign Target]]
