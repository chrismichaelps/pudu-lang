---
type: module
path: "@root/test/Pudu/Type/Check/ConformSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, type-checker, traits]
aliases: [Type Check Conform Spec]
---

# Type Check Conform Spec

## Purpose and interface

Exports `conformProperties`, registered in [[Type Test Coordinator]], and its three tests.

- `testImplementationMembers` covers a complete implementation, a default written again, a member left out, one the trait does not declare, a misspelled one and a repeated one.
- `testImplementationSignatures` covers the declared signature, another name for a type parameter, and each way a signature can differ: result, parameter, count, type parameters, receiver, asynchrony and an extra bound.
- `testImplementationSelf` writes the receiver as `&Self` and in full, on a target whose argument is a type the module declares.

## Grill Log

- **Q:** Why expect exact lists of codes? **A:** One mistake must give one diagnostic, and a misspelled member is two facts: one member is missing and another is unknown.

## Referenced by

[[src/test/_MOC]] · [[Type Check Conform]] · [[Type Test Coordinator]]
