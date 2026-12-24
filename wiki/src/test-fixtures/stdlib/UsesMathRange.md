---
type: module
path: "@root/test-fixtures/stdlib/UsesMathRange.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, numeric]
aliases: [Uses Math Range]
---

# Uses Math Range

## Purpose and interface

Checks that [[Std Math]] answers every result that fits its type, at the edges of `Int` and of the eight-bit widths. Covers powers and modular powers, binomial coefficients, integer roots, divisors, digit counts, branchless min, max and abs, and primality at the largest values, including primes past the bound below which the answer is exact. The spec that runs it is [[Protocol Evaluation Spec]] (`test/Pudu/Compiler/Program/Eval/ProtocolSpec.hs`).

`main` returns an array with the number of mistakes per group, in the order powers, roots, divisors, extremes and primes. The expected result is `[0, 0, 0, 0, 0]`. Each call sits beside its expected answer in the fixture, so a failing line can be read without running the program.

## Grill Log

- **Q:** Count mistakes or return the answers? **A:** Count per group, so a failure names the group and the fixture states each expected answer beside its call.

## Referenced by

[[00-INDEX]] · [[test-fixtures/_MOC]] · [[Std Math]]
