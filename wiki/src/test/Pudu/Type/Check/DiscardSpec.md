---
type: module
path: "@root/test/Pudu/Type/Check/DiscardSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, type-checker, discard]
aliases: [Type Check Discard Spec]
---

# Type Check Discard Spec

## Purpose and interface

Tests for discarded collection results in loops and no-else branches. A method that returns a new collection and is called as a statement discards its result, which is reported as W3002. The spec checks that:

- a discarded push is W3002 in the body of `for`, `while`, `while let`, `loop`, `if` without else, and `if let` without else
- assigning the result back, or using it as the value of an if-else or if-let-else, is clean
- a user-defined method named `push` on a user type is not treated as the collection method

Exports `testDiscardedBlockResults`.

## Grill Log

- **Q:** Why is a discarded result a warning and not an error? **A:** The call is valid and runs; the value is simply unused. The warning points at a probable mistake, such as expecting the collection to change in place, without rejecting code that is legal.
- **Q:** Why is the check tied to the collection method rather than any discarded value? **A:** Ordinary calls discard values deliberately, for example for their effects. Only a method known to return a changed copy of its receiver is a likely mistake, so the rule is narrow.

## Referenced by

[[00-INDEX]]
