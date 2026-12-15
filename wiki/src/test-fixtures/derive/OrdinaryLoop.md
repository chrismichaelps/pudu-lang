---
type: module
path: "@root/test-fixtures/derive/OrdinaryLoop.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, derive, comptime]
aliases: [Derive Ordinary Loop]
---

# Derive Ordinary Loop

## Purpose and interface

Fixture for a `comptime for` loop written in an ordinary function, outside any derive strategy. The function `run`
takes an array of integers and sums them with a compile-time loop. The fixture checks how a compile-time loop over a
runtime parameter is treated, as distinct from the loops that a derive strategy expands over type metadata.

## Grill Log

- **Q:** Why keep an ordinary function beside the derive fixtures? **A:** A compile-time loop is valid in a derive
  body and in a plain function, and the two contexts must be judged by the same rule.

## Referenced by

derive/LoopMistake
