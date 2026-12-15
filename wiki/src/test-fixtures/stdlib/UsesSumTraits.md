---
type: module
path: "@root/test-fixtures/stdlib/UsesSumTraits.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Sum Traits]
---

# Uses Sum Traits

## Purpose and interface

A trait implemented for a sum type.

A value names the variant it is, and an implementation is written for the type that declares the variant, so calling a method on a `Circle` has to reach `impl Shaped for Round` through what `Circle` belongs to.

Imports:

- none

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** A trait implemented for a sum type.

## Referenced by

[[Testing]]
