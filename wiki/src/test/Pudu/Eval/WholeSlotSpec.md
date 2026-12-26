---
type: module
path: "@root/test/Pudu/Eval/WholeSlotSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, runtime, vm]
aliases: [Test Eval Whole Slot]
---

# Test Eval Whole Slot

## Purpose and interface

Property suite for the copy of a register slot in a loop of the register VM ([[Eval Vm Tagged]]). A slot is
16 bytes: a header word, holding the kind and a length or tag, and a payload word. A loop that only moves a
value with a length or tag must move both words. The suite covers names, array elements, record fields and
sum values moved in a loop, and elements of a dynamic type.

The module exports `wholeSlotProperties`, a list of named properties for the test runner. It uses `agrees`
from [[Eval Vm Coverage Tests]].

## Algorithm and invariants

- Each program in the first property moves text, `Option` and sum values between names, array elements and
  record fields inside a `for` loop. Its result is compared with the evaluator under `PUDU_VM=off`, through `agrees`.
- The dynamic-type property moves elements of an array of a `dynamic` type in a loop. The elements are a float, a
  bool and a record with a sum method, so each element must keep its own kind. Its result is compared with the
  evaluator through `agrees`.
- The second property runs generated machine code and the interpreter on random sequences of moves between
  registers 0 to 7, an array and a record. Each sequence ends with a return of 0.
- The generated code and the interpreter must give the same fault and the same header and payload word of
  every slot the sequence can reach, so a header left at an old length shows as a difference.
- The registers hold values with a length, and the indices 0 to 3 are integers, so the moves cross both kinds
  of slot.

## Failures and negative logic

A property fails when a loop result differs from the evaluator, when the generated code reports a fault that
the interpreter does not report, or when any header or payload word differs between the generated code and the
interpreter. A run that returns a fault is not a pass.

## Grill Log

- **Q:** Why compare raw slot words as well as values? **A:** A stale length or tag in a header does not change
  the payload, so a comparison of values alone would pass a loop that keeps the old header. Comparing the header
  and the payload words with the interpreter catches it. Resolved 2026-12-25.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Coverage Tests]] · [[src/Pudu/Eval/_MOC]]
