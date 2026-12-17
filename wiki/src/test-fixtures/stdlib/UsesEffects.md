---
type: module
path: "@root/test-fixtures/stdlib/UsesEffects.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, effects]
aliases: [Uses Effects]
---

# Uses Effects

## Purpose and interface

A word-count utility that reads a file, counts words, reports the result and removes its scratch directory. It exercises the file, environment and clock modules together and is kept small so each effect is visible in the main function.

## Grill Log

- **Q:** Why is the scratch directory unique to this run? **A:** A directory made for this run alone means concurrent runs do not share files and the fixture leaves nothing behind.

## Referenced by

[[00-INDEX]]
