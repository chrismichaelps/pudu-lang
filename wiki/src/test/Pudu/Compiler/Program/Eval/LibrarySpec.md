---
type: module
path: "@root/test/Pudu/Compiler/Program/Eval/LibrarySpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, compiler, evaluation]
aliases: [Library Spec]
---

# Library Spec

## Purpose and interface

Runs the standard-library fixtures added for the Std gap modules and requires each one to answer the number
of held assertions it states. Exports `testLibraryEvaluation`.

| Fixture | Held assertions |
|---|---|
| [[Uses Text Case All]] | 17 |
| [[Uses Process Words All]] | 19 |
| [[Uses Text Encoding All]] | 20 |
| [[Uses MessagePack All]] | 55 |
| [[Uses Concurrent Flight All]] | 11 |

## Grill Log

- **Q:** Why a separate module instead of adding these to the runtime or protocol specs? **A:** Those specs are
  already past the file-size limit, so new groups go in their own module. _Rejected:_ growing the existing
  specs further.
- **Q:** Why does each fixture answer a count rather than only a pass or fail? **A:** A missing assertion lowers
  the count, so the spec fails. A fixture that quietly loses a check would otherwise still pass. _Rejected:_ a
  bare pass flag from each fixture.

## Referenced by

[[00-INDEX]] · [[Compiled Spec]]
