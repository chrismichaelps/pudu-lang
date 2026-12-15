---
type: module
path: "@root/test-fixtures/program29/HiddenOne.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 Hidden One]
---

# Program29 Hidden One

## Purpose and interface

Provider fixture. Declares a private record `Hidden` with an `Int` field, re-exposes it as the exported alias `Public`, and exports `keep` and `make`. `make` returns the private type through the module boundary.

## Grill Log

- **Q:** Why export an alias to a private type rather than the type itself? **A:** The alias lets callers hold the value as `Public` without the name `Hidden` being exported.

## Referenced by

[[Program29 Hidden Collision]]
