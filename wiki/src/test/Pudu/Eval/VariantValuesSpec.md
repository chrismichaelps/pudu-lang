---
type: module
path: "@root/test/Pudu/Eval/VariantValuesSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, runtime, vm]
aliases: [Test Eval Variant Values]
---

# Test Eval Variant Values

## Purpose and interface

Property suite for variants that hold several parts, parts of any kind, `Result` with the `?` operator, and every pattern a
loop may test a variant with, run by the register VM ([[Eval Vm Tagged]]). A variant here is an `Option`, a `Result`, or a
declared sum.

The module exports `variantValuesProperties`, a list of named properties for the test runner. It uses `agrees` from
[[Eval Vm Coverage Tests]].

## Algorithm and invariants

- The several-parts property builds variants with two or three parts, with text, arrays and tuples as parts, and matches them
  inside a loop. It also returns a tuple from a called body and takes it apart with a `let` pattern.
- The `Result` property moves `Ok` and `Err` through a loop, pushes them into an array, and reads them with `?` inside a
  called body.
- The pattern property tests text, characters, integer ranges, alternatives, and tuples with literal parts inside a loop.
- The recursive property builds a sum that holds a sum through a loop, and a record that holds an `Option` of itself. Such a
  value keeps its kind on the evaluator, so the property checks the answer is the same.
- The random property generates 60 programs. Each runs up to seven statements inside a loop of six turns, over the names
  `xs`, `s`, `t`, `o`, `r`, `all`, and `n`. The statements build, pass on and take apart variants, and call `twice`, which uses `?`.
- Every property compares its result with the evaluator under `PUDU_VM=off`, through `agrees`.

## Failures and negative logic

A property fails when a result differs from the evaluator. A program the checker rejects also fails, because `agrees`
refuses it. A variant the VM does not carry keeps its loop on the evaluator, which gives the same answer, so such a loop
passes; it is not counted as lowered.

## Grill Log

- **Q:** Why check variants with several parts through a loop rather than once? **A:** A variant built once does not reach
  the storage a loop carries from one turn to the next, and the reads of its parts differ once that storage is shared. Resolved 2026-12-25.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Coverage Tests]] · [[src/Pudu/Eval/_MOC]]
