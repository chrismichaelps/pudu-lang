---
type: module
path: "@root/test/Pudu/Lsp/JsonSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, lsp, json]
aliases: [Lsp Json Spec]
---

# Lsp Json Spec

## Purpose and interface

Property and shape tests for the JSON reader and writer used by the language server. The spec checks that:

- any generated value encodes and parses back to the same value
- the request shapes an editor sends (a request object, a position, a string identifier, nested objects,
  whitespace between tokens, empty containers) parse, and an absent member reads as nothing
- escapes decode to the scalars they name, a surrogate pair joins into one scalar, and an unpaired surrogate,
  an unknown escape, or a short hex escape is refused
- numbers read as written, and a bare sign, a leading or trailing point, or an exponent without digits is refused
- malformed input (empty text, unclosed containers, missing values, unquoted keys, trailing content) is refused
- whole numbers encode without a fractional part, and a fractional number keeps its point

Exports `jsonProperties`.

## Grill Log

- **Q:** Why must the generated values halve their size at each level? **A:** A size that does not shrink
  makes the generator a process that may never end, so a container's children are generated at half the
  parent size and the total node count stays bounded.
- **Q:** Why is trailing content after a complete value treated as a failure? **A:** A framing error that
  leaves bytes behind would otherwise be absorbed silently, so the reader refuses the whole message.

## Referenced by

[[00-INDEX]]
