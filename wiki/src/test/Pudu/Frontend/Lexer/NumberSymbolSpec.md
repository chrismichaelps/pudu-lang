---
type: module
path: "@root/test/Pudu/Frontend/Lexer/NumberSymbolSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, lexer, number]
aliases: [Number Symbol Spec]
---

# Number Symbol Spec

## Purpose and interface

Property tests for the number and symbol scanners of the lexer. The spec checks that:

- valid integer literals (decimal, binary, octal, hexadecimal, with width suffixes and underscores)
  and valid float literals (with exponents and width suffixes) stay as single tokens with no diagnostic
- malformed numeric candidates become one invalid token with the diagnostic code for a malformed
  number and the exact message and span
- a range operator, a trailing dot, a dot before a name, and a minus sign are split from numbers
  correctly
- every closed symbol scans to its own token using the longest match, and an unknown character or a
  name is refused by the symbol and number scanners

Exports `numberSymbolProperties`.

## Grill Log

- **Q:** Why is a malformed numeric candidate one invalid token rather than several tokens? **A:** The
  span covers the whole candidate, so the diagnostic points at the complete malformed literal and a
  later parse does not see fragments of it.
- **Q:** Why do the symbol tests iterate every symbol kind? **A:** A new symbol that is not wired into
  the longest-match scan would otherwise pass silently. Iterating the full enumeration makes every
  closed symbol a required case.

## Referenced by

[[00-INDEX]]
