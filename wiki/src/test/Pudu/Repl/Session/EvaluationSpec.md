---
type: module
path: "@root/test/Pudu/Repl/Session/EvaluationSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, repl, evaluation]
aliases: [Repl Session Evaluation Spec]
---

# Repl Session Evaluation Spec

## Purpose and interface

Tests for evaluation inside the interactive session: diagnostic locations, static type inspection, loaded
files, loops, traits, runtime errors, recursion and return, control transfer, iteration edge cases, operators,
and match expressions. The spec checks that:

- a diagnostic is reported against the line the reader typed, and the summary counts it once
- a type query for an expression that fails at run time still has a static type, a compile failure is reported,
  and a statement has no expression type
- a loaded file does not change the types of entries typed afterwards
- `while`, `loop`, `for`, and `continue` accumulate across iterations, and a loop variable persists afterwards
- a method dispatches on its receiver's type, a trait's default member is inherited, and a bounded generic
  function accepts only a type that implements the bound (E3012 otherwise)
- a division by zero, an out-of-range index, an undefined name, a non-exhaustive match, and a type mismatch
  each yield their own code, and a runtime error leaves the session unchanged
- recursion computes its result, `return` exits the function before the trailing expression, and `return`
  escapes a loop
- `break` and `continue` are confined to their owning loop, a labelled break carries a value out of nested
  loops, a break outside a loop (E2016) or to an unknown label (E2017) is caught, and a `for` loop cannot carry a value (E3029)
- an empty tuple or string iterates zero times, a loop that breaks first skips its body, and nested loops multiply
- `&&` and `||` short-circuit, tuples and strings index, a negative or out-of-range index is E7004, and ranges
  have their own printed form, length, and conversion
- match arms select by literal, wildcard, guard, binding, tuple, and inclusive range
- an orphaned operator at the start of an entry is E1040 and does not change any binding

Exports `evaluationProperties` and the named evaluation tests.

## Grill Log

- **Q:** Why does a loop's control transfer stop at a closure boundary? **A:** A closure may be called after
  its defining loop has ended, so a break inside it would have no loop to leave. The checker refuses the
  break at the closure (E2016) rather than letting it escape.
- **Q:** Why is a range printed as its ends and not its values? **A:** A range is a value that describes
  the numbers between its ends, and materialising them would cost time and memory for a large range. The
  reader converts a range to values only when asked with a conversion.

## Referenced by

[[00-INDEX]]
