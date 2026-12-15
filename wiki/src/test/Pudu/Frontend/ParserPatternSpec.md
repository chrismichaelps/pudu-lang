---
type: module
path: "@root/test/Pudu/Frontend/ParserPatternSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, parser, pattern]
aliases: [Parser Pattern Spec]
---

# Parser Pattern Spec

## Purpose and interface

Tests for pattern parsing. Each pattern is rendered to a compact shape string. The spec checks that:

- wildcards, bindings, integer, string, boolean, and null literals classify exactly, and a negative
  literal keeps its sign and spans it
- constructors take positional payloads, qualified paths, record payloads, and nest
- tuples group a single member without a comma and nest; a trailing comma is admitted
- record patterns bind by shorthand or rename a field, and an explicit rest marker is recorded
- alternatives join with `|`, and ranges with `..` or `..=` over literals, including negative bounds
- sequence patterns name elements from the front, the back, or both, with a rest that binds or ignores the
  remainder; two rests in one sequence are refused with E1050
- an invalid pattern start is reported once with E1050 at its offset; an unclosed tuple with E1000
- a deeply nested pattern reports the nesting budget once with E1099

Exports `parserPatternProperties`.

## Grill Log

- **Q:** Why is a sequence allowed only one rest marker? **A:** With two rests, the elements that fall
  between them could not be assigned to a single position, so the pattern would have no defined binding.
  The parser refuses the second rest rather than choosing an arbitrary split.
- **Q:** Why is a single parenthesised member not a tuple? **A:** A tuple of one needs a trailing comma
  to be distinct from grouping, so `(only)` is the pattern `only` and the comma decides the shape.

## Referenced by

[[00-INDEX]]
