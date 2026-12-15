---
type: module
path: "@root/test/Pudu/Frontend/ParserExpression/Common.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, parser, expression, helper]
aliases: [Parser Expression Common]
---

# Parser Expression Common

## Purpose and interface

Shared fixtures for the expression parser tests. It holds:

- `parse`, which lexes an expression, runs the expression parser over it, and returns the node, the
  remaining token, and the diagnostics
- `validShape`, which renders a result as its shape when the input was consumed cleanly and with no
  diagnostics, and otherwise as an explicit invalid marker naming the remaining token and the codes
- shape renderers for expressions, patterns, record fields, arms, and literals, used to compare parse
  results as text
- accessors for codes, help texts, diagnostic offsets, and the remaining token

Exports the names listed in its module header.

## Grill Log

- **Q:** Why do the shape renderers produce text rather than compare syntax trees? **A:** The tree carries
  spans, which differ for every input, so comparing trees would make each test depend on offsets. A shape
  string records only the structure the test is about.
- **Q:** Why does `validShape` report a non-empty remainder as invalid rather than rendering the part it
  parsed? **A:** A partially consumed expression would look correct in a shape comparison. Reporting the
  leftover token forces each case to state the whole input was accepted.

## Referenced by

[[00-INDEX]]
