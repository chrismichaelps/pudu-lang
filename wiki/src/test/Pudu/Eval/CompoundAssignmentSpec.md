---
type: module
path: "@root/test/Pudu/Eval/CompoundAssignmentSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, runtime, vm]
aliases: [Test Eval Compound Assignment]
---

# Test Eval Compound Assignment

## Purpose and interface

Property suite for compound assignment, `place op= value`. Each property runs a program through the evaluator, and where it is a loop, also through the register VM ([[Eval Vm Tagged]]).

The module exports `compoundAssignmentProperties`, a list of named properties for the test runner. It uses `agrees` from [[Eval Vm Coverage Tests]].

## Algorithm and invariants

- Every operator, `+=` through `*|=`, is run against its written-out form, `x = x op (value)`, on an unsigned eight-bit name, so that overflow and wrapping are exercised.
- Places are fields, array elements, nested elements, text, and floats. Each is updated and read back as a tuple.
- An index that calls a function is worked out once. A counter in the function shows how many times it ran, and the value and the element show the order.
- Refusals are checked by code: assigning to a `let`, a missing name, a literal as a place, a type mismatch, and a compound update inside a closure.
- Loops of compound updates agree with the evaluator, including text growth and a fixed-width counter.
- Random programs of up to eight compound updates run in a loop. Each program is compared with the same program written with the operator spelled out.

## Failures and negative logic

A property fails when a compound update differs from its written-out form, when an index runs more than once, or when a refused form is accepted with a different code. A loop whose result differs from the evaluator also fails.

## Grill Log

- **Q:** Why compare each operator with its written-out form rather than fixed values? **A:** The written-out form is the meaning, so an equal answer shows the compound form adds nothing. Fixed values still appear in the place and index cases. _Rationale:_ the check follows the definition, not a copy of it. Resolved 2026-12-25.
- **Q:** Why count calls in an index? **A:** An index that runs twice gives a wrong answer that the other properties can miss. _Rationale:_ a counter is the simplest observable of how often an index ran. Resolved 2026-12-25.

## Referenced by

[[Eval Vm Coverage Tests]] · [[Syntax Compound]] · [[src/Pudu/Eval/_MOC]] · [[src/test/_MOC]]
