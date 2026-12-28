---
type: module
path: "@root/test/Pudu/FormatSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, format]
aliases: [Format Spec]
---

# Format Spec

## Purpose and interface

Property and shape tests for the source formatter. The formatter may change only whitespace, so the
spec checks that:

- the token kinds and lexemes are the same before and after formatting, in the same order
- formatting is idempotent
- every comment is kept

It also checks layout rules with exact expected output:

- indentation follows brace depth, and a standalone `else` aligns with its `if` or `let`
- a wrapped parameter list belongs to its declaration, and a leading parenthesis that begins a
  statement stays where it is
- a list written one item to a line keeps its items level
- a line opening with a prefix operator starts its own statement
- a wrapping operator that opens a line stays spaced: after an operand, `&- 1` keeps its space
- spacing inside a line, set and macro literals, if-let chains, record and body braces, labels,
  update records, function-literal bars, ranges and patterns, and template bounds
- imports sort with standard-library imports first
- input that does not lex is returned unchanged with no change reported
- runs of blank lines collapse to one

Exports `formatProperties`.

## Grill Log

- **Q:** Why does the token comparison erase spans? **A:** Formatting moves offsets by design, so the
  check compares which tokens exist and what they say, not where they sit in the file.
- **Q:** Why is unlexable input returned untouched? **A:** A formatter that rewrites text it cannot read
  would lose work, so the formatter refuses to change a file it cannot tokenise.

## Referenced by

[[00-INDEX]]
