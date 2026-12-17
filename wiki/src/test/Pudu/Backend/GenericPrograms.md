---
type: module
path: "@root/test/Pudu/Backend/GenericPrograms.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Backend Generic Programs]
---
# Backend Generic Programs

Exports genericSuccessPrograms (label, source, expected stdout) and
genericRefusalPrograms (label, source), for [[Native Generics]].

Resolved Grill Log: the successes run one generic function at several types
and nested in itself, build, read, update, compare, match and render generic
records at two argument types, call bounded generics that reach inherited
defaults and generic implementations (including a bounded generic calling
another), and recurse over a generic sum. The refusals fail inside a copy and
inside a default reached through a bound, each at its own source.

[[Backend Module Programs]] runs them and [[Backend Text Leak Tests]] counts
the successes' allocations.

## Grill Log

- **Q:** Why are generic successes compared with stdout? **A:** A generic that resolves to the wrong instance prints a different value, so the output is the check.
- **Q:** Why are generic refusals a separate list? **A:** An unsatisfied constraint must refuse at compile time or run time, which is a separate outcome from a satisfied one.

## Referenced by

[[Native Generics]] · [[Backend Module Programs]] · [[Backend Text Leak Tests]]

## Members through a type parameter (#819)

One success program reaches static members, a default and a `Self`-returning
member through `T` for a record, a generic owner `Box[T]` (whose own `made`
recurses through `build`), built-in `Int` and nested generic calls. One refusal
program divides by zero inside a member reached through `T`, which must fail at
the member's own source, as the interpreter does.
