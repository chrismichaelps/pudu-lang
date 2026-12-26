---
type: module
path: "@root/test/Pudu/Type/Check/ControlFlowSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, type-checker, control-flow]
aliases: [Type Check Control Flow Spec]
---

# Type Check Control Flow Spec

## Purpose and interface

Type checker tests for control flow, branches, loop iteration, and error cascading. The spec checks that:

- branches of `if` and `match` unify, a branch that returns, breaks, or continues has type Never, and a condition must be Bool
- a block's bindings end with the block, so a shadow inside a block, branch, or loop body does not leak, and a name declared only in an ended block is unresolved (E2010)
- `if let` and `while let` bind a matching payload inside their body only, and an irrefutable `while let` is refused (E1058)
- `?` unwraps an Option or Result inside a function whose return type is the matching carrier, a mismatched carrier is refused, and a plain return type is E3011
- `let ... else` binds the pattern for the rest of the block, requires a diverging fallback (E3036), and refuses a wildcard or tuple pattern that cannot fail (E1057)
- a match arm that only passes a failure through is reported as a `?` opportunity (W3003), while a transformed or re-carried failure is not
- exported functions and bindings need annotated types (E3010), and a private function may infer
- a single mistake is reported once, an unresolved name is not also a type error, and a for loop binds the element type of what it iterates
- a parameter bounded by a sequence trait yields the bound's item type, and a parameter with no such bound is refused (E3030)
- a disagreeing match arm, `else` branch, or array or set element is reported at the place it is written, not at the whole expression

Exports `controlFlowProperties` and the named control-flow tests.

## Grill Log

- **Q:** Why does a diverging branch have type Never rather than being excluded from unification? **A:** A branch that returns, breaks, or continues produces no value for the join. Giving it type Never lets it fit any expected type, so `if` can yield a value from the other branch alone.
- **Q:** Why is a pass-through failure arm reported as a warning and not an error? **A:** The program is valid. The warning points at the spelled-out match that `?` would express, and the author may still want the explicit form.
- **Q:** Why does an unresolved name suppress type errors at the same site? **A:** A name that does not resolve has no type, so a type error on it would be a second report of the same mistake.

## Referenced by

[[00-INDEX]]
