---
type: module
path: "@root/test/Pudu/Frontend/ParserStateNameSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, parser, state]
aliases: [Parser State Name Spec]
---

# Parser State Name Spec

## Purpose and interface

Tests for the parser state primitives and for module-path parsing. The spec checks that:

- reading past the end of an empty token stream yields an end-of-file token located at the end of the
  source, and a foreign end-of-file token is normalised to the current source
- matching a closed symbol advances exactly once, and the end check reports the end afterwards
- the recursion budget, when exhausted, reports E1099 exactly once
- a module path keeps its segments, and a path with a lower-case segment is refused with E1011, a
  trailing dot with E1000, each at its own offset
- a path of several hundred segments reports E1099

Exports `parserStateNameProperties`.

## Grill Log

- **Q:** Why does reading an empty token stream return an end-of-file token instead of failing? **A:** Each
  parse step reads the current token unconditionally, so the state must always have one to return. The
  end-of-file token carries the end position, which keeps diagnostics pointed at the right place.
- **Q:** Why is the budget diagnostic emitted only once? **A:** Once the budget is exhausted every enclosing
  call would fail too, and reporting each one would bury the single real cause.

## Referenced by

[[00-INDEX]]
