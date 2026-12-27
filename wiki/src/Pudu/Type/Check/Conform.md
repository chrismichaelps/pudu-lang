---
type: module
path: "@root/src/Pudu/Type/Check/Conform.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
tags: [module, semantics, traits]
aliases: [Type Check Conform]
---

# Type Check Conform

## Purpose

Hold an implementation to the trait it names, so a call through a bound runs as it was checked.

## Interface

```
data Promise = Promise { promiseArities, promiseBounds, promiseType }
checkMembers :: Text -> [Located Function] -> Trait -> Impl -> Checker ()
checkSignature :: Text -> Located Text -> Promise -> Promise -> Checker ()
signatureAgrees :: Type -> Type -> Bool
```

| code | reported when an implementation |
|---|---|
| `E3123` | leaves out members the trait gives no body; one diagnostic names them all |
| `E3124` | writes a member the trait does not declare |
| `E3125` | gives a member another signature, or asks a type parameter for a bound the trait does not promise |
| `E3126` | writes one member more than once |

- `checkMembers` compares names. The members the trait's own bodies supply are given to it by [[Type Check Inherit]].
- `checkSignature` compares a written member with its promise. [[Type Check Method]] states both in the implementation's names: `Self` and the trait's parameters are replaced by what the implementation gives them, and the member's own type parameters by the names written here.
- `signatureAgrees` compares two types with every unwritten part open. A default argument does not change a signature.

## Invariants

- An implementation without a diagnostic from this module provides every member of its trait, each with the declared signature and one body.
- A receiver is part of the signature: `&Self` and `&mut Self` do not agree.
- Only implementations written in the module being checked are judged. An installed interface was judged in its own module.
- A trait the module cannot name is reported elsewhere and judges nothing here.

## Grill Log

- **Q:** Why is this needed when each call is checked? **A:** A call through `T: Greet` is checked against the trait and runs the implementation. Nothing else compares the two, so an implementation without the member, or with another signature, stopped the program with `E7001` or `E7003` in the generic function.
- **Q:** Are the four conditions enough? **A:** Completeness and agreement together mean that every member a bound promises runs with the signature the caller was checked against, and writing each member once means there is one body to run. This was stated and proved apart from this repository, with a counterexample for each of the first two.
- **Q:** Why refuse an extra member, which harms no call? **A:** It is a misspelled one far more often than a helper, and a helper has a place as a function of the module.
- **Q:** Why may a member ask for fewer bounds and not more? **A:** A caller proves what the trait promises. A member that asks for less is still given enough; one that asks for more would use something nobody proved.
- **Q:** Why not reuse unification for the comparison? **A:** It reports the first part that differs, as a mismatch of two values. Here the reader needs both signatures whole. Unification runs after the two agree, to settle what was left unwritten.

## Dependencies and consumers

- **Requires:** [[Type Env]], [[Type Unify]], [[Type Value]], [[Syntax Tree]].
- **Consumed by:** [[Type Check Method]].

## Referenced by

[[src/Pudu/Type/_MOC]] · [[Type Check Method]] · [[Type Check Conform Spec]]
