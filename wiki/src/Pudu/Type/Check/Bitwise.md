---
type: module
path: "@root/src/Pudu/Type/Check/Bitwise.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
tags: [module, semantics, operators, bitwise]
aliases: [Type Check Bitwise]
---

# Type Check Bitwise

## Purpose

Type `|`, `&` and `^` as operators on two integers of one type, and refuse every other operand with `E3119` before a backend can reach it.

## Interface

```
bitwiseOperators :: Set Text
bitwiseType :: Span -> Text -> Type -> Type -> Checker Type
```

- `bitwiseOperators` is the set of spellings this rule types: `"|"`, `"&"` and `"^"`. [[Type Check Rule]] dispatches on membership in it.
- `bitwiseType` unifies the two operands, then inspects the shared type after zonking. An integer of the family (`Int8` through `Int128`, `Int`, `UInt8` through `UInt128`, `UInt`, `BigInt`) is the result. `Bool` is refused with a spelling hint: `|` names `||`, `&` names `&&`, and `^` names `!=`. A type variable, a type parameter, an applied type, an error type and the never type are returned unchanged, so their use decides. Every other concrete type, including the unit type `()`, text, floats, characters, tuples, functions, references, other nominal types and dynamic types, is refused with the integer hint.
- A refusal reports `E3119` at the operator's span, names the operator and the type it was given, and answers `ErrorType` so the rest of the expression is not checked twice.

## Invariants

- The integer family here is the family both backends implement for the three operators. A type admitted by this module runs; a type refused here never reaches the backends.
- Both operands unify before the test, so a mismatched pair is the unification diagnostic (`E3001`) and not a second `E3119`.
- The spelling table is the only place a logical operator is named for a `Bool` operand. The other refusals share one hint.
- The integer test is an allowlist, and the default is refusal. A type form added later cannot pass the checker unless it is named as an integer or as a deferred form.

## Grill Log

- **Q:** Why are bitwise operators integers only, when a `Bool` could be given bit semantics? **A:** The backends define the three operators on the integer family. Admitting `Bool` let the checker pass a program that then stopped at run time with `E7001`. Refusing it here moves the failure to the operator, where the program can be fixed. _Rejected:_ giving `Bool` a bit meaning, which would make `a | b` mean two different things on two types with no visible difference in the source.
- **Q:** Why does a `Bool` operand get a spelling hint rather than only the general refusal? **A:** A `Bool` writer almost always meant the logical operator. The hint names it: `||`, `&&`, or `!=` for exclusive or. The general hint is kept for every other type, where no single spelling is the answer. _Rejected:_ one message for all refusals, which tells a `Bool` writer nothing they did not already know.
- **Q:** Why is a type parameter left open rather than refused? **A:** A generic operand is decided at its use. A function written over `T` that is called with integers is well typed, and refusing `T` at the definition would reject a program that the use makes correct. The use is checked, and a non-integer instantiation is refused there. _Rejected:_ requiring a numeric bound in every generic body, which this language does not yet express as a trait.
- **Q:** Why refuse by default rather than list the refused shapes? **A:** A list of refused shapes fails open: a new type form that is not on the list reaches a backend that has no bitwise operation for it. Admitting only the integer family, and refusing everything else unless it is a type variable or a form whose use decides, means a new form is refused until someone decides otherwise. _Rejected:_ a list of refused shapes, which needs every new type form to be added to it by hand.
- **Q:** Why a separate module instead of more rules in [[Type Check Rule]]? **A:** [[Type Check Rule]] is over 1200 lines and already holds the closed table of operator, call, member and literal rules. The bitwise rule is one self-contained decision with its own spelling table and its own tests, so it lives beside its siblings and is checked alone. _Rejected:_ growing the table in place, which would push the module further past the reviewable size.

## Dependencies and consumers

- **Requires:** [[Type Env]], [[Type Unify]], [[Type Value]], [[Semantic Prelude]].
- **Consumed by:** [[Type Check Rule]].

## Referenced by

[[src/Pudu/Type/_MOC]] · [[Type Check Rule]] · [[Type Check Bitwise Spec]]
