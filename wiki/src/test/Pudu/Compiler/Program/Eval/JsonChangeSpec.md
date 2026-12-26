---
type: module
path: "@root/test/Pudu/Compiler/Program/Eval/JsonChangeSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, test, json, json-pointer, json-patch, slotmap, evaluation]
aliases: [Json Change Spec]
---

# Json Change Spec

## Purpose and interface

Runs the three fixtures that cover JSON addresses, JSON patches, and slot maps through the ordinary
compiler and evaluator. It exports `testJsonChanges`, which [[Program Evaluation Tests]] registers as
"an imported module is linked into evaluation: changes to JSON and slot maps".

Each fixture returns an exact count of held assertions, and the property names the claim that failed
when a count differs:

| Claim | Fixture | Expected |
|---|---|---|
| an address reads, adds, removes and replaces one value | [[Uses Json Pointer All]] | 45 |
| a patch applies whole, and the difference of two values is one | [[Uses Json Patch All]] | 65 |
| a key finds its own item or nothing | [[Uses Slot Map All]] | 19 |

## Governance and algorithm

Each entry is compiled from `test-fixtures/stdlib` and evaluated, so the imports resolve the same way
a program's do. The spec does not run the modules directly: an exact count from the evaluated fixture
catches an assertion that stops being checked, as well as one that starts failing.

## Grill Log

- **Q:** Why compare counts rather than a single true or false? **A:** A fixture that quietly stopped
  running some of its assertions would still answer true. An exact count names the change, and a
  deliberate change to a fixture is one edit to the expected number here.
- **Q:** Why are the three claims in one spec? **A:** They test one area, values that change without
  being edited in place, and registering them together keeps the evaluation group that lists them
  in one place.

## Referenced by

[[Program Evaluation Tests]] · [[Std Json Pointer]] · [[Std Json Patch]] · [[Std SlotMap]]
