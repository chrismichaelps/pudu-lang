---
type: module
path: "@root/test/Pudu/Type/Check/SystemSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, type-checker, references, concurrency, unsafe]
aliases: [Type Check System Spec]
---

# Type Check System Spec

## Purpose and interface

Type checker tests for references, marker traits, unsafe regions, compile-time functions, concurrency, and recorded types. The spec checks that:

- a reference is dereferenced with `*` in either direction, a borrow is not a value (E3001), dereferencing a non-reference is E3020, and `&Self` dereferences to `Self`
- `Copy`, `Send`, and `Sync` follow structural rules: scalars, shared borrows, and aggregates of copyable parts are `Copy`, owned text and growable collections are not (E3012), and an exclusive borrow never copies
- `Copy` cannot be implemented by hand (E3021)
- calls to unsafe functions require an enclosing unsafe region (E3023), a named region grants only the capabilities it names, and a region with nothing to grant or an unused capability is reported (W3001)
- `null` requires the `null` capability (E3024), and a capability name outside the closed vocabulary is E1044
- compile-time functions may call other compile-time functions but not runtime ones, may not be async or unsafe (E3025), and a constant folds at compile time, with a failing or unbounded constant reported as E7004 or E7002
- an async call has a `Task` type with its success and failure channels, `.await` is confined to async functions (E3016) and accepts only a `Task` (E3017), and an async function needs annotated parameters and return type (E3010)
- an async scope requires an async function (E3026)
- the type of an expression is recorded so tooling can report it

Exports `systemProperties` and the named system tests.

## Grill Log

- **Q:** Why are `Copy`, `Send`, and `Sync` derived from structure rather than declared? **A:** Each is a property of the parts. Deriving them keeps a type from claiming a capability its fields do not have, and forbidding a hand-written `Copy` keeps that derivation the only source.
- **Q:** Why are compile-time functions barred from reaching runtime declarations? **A:** A constant is fixed before the program runs, so a call that depends on runtime state would make its value depend on something that does not yet exist. The checker refuses the reach at the function's declaration.

## Referenced by

[[00-INDEX]]
