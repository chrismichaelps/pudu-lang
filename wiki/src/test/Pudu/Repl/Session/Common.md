---
type: module
path: "@root/test/Pudu/Repl/Session/Common.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, repl, helper]
aliases: [Repl Session Common]
---

# Repl Session Common

## Purpose and interface

Shared helpers for the REPL session tests. It holds:

- `feed`, which submits a list of entries in order, threading the session from each result into the next
- `submit`, a direct alias of the session's entry submission
- `valueOf`, which renders an entry's value or the word `none` when it has none
- `codesOf` and `codeOf`, which return the diagnostic codes of an entry's result
- `headName`, which gives the name of a nominal type, or a placeholder for any other type
- `loadFixture`, which loads the small REPL fixture file into a fresh session

Exports `codeOf`, `codesOf`, `feed`, `headName`, `loadFixture`, `submit`, and `valueOf`.

## Grill Log

- **Q:** Why does `feed` thread the session through every entry instead of starting each from empty?
  **A:** A test often needs an earlier binding or declaration to be visible, and the session is the only
  place those live. Threading the result forward matches how the interactive prompt behaves.
- **Q:** Why does `headName` return a placeholder rather than failing for non-nominal types? **A:** Most
  callers only need to check the head of a type they expect to be nominal. A placeholder lets a mismatched
  type appear as a visible difference in the assertion rather than stopping the test.

## Referenced by

[[00-INDEX]]
