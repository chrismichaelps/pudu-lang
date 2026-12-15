---
type: module
path: "@root/test/Pudu/Frontend/Lexer/ScannerSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, lexer]
aliases: [Scanner Spec]
---

# Scanner Spec

## Purpose and interface

Tests for the lexer's leaf scanners: predicate consumption, trivia, identifiers, and keywords. The
spec checks that:

- a predicate consumes the longest matching prefix and nothing when it does not match
- whitespace and line comments are kept as leading trivia, in order, with exact text
- block comments nest, and a deep nesting stress input is still one complete trivia run
- an unterminated block comment becomes trivia with diagnostic code E0003, spanning the whole run
- identifiers accept Unicode letters and decimal digits after the first character, and a combining mark
  ends an identifier
- a reserved word is a keyword only when it matches exactly, and a longer word with the same prefix
  stays an identifier

Exports `scannerProperties`.

## Grill Log

- **Q:** Why do block comments nest? **A:** A commented-out block may itself contain a comment, and the
  span must end at the matching outer close, so the scanner tracks depth rather than stopping at the
  first close marker.
- **Q:** Why does an unterminated block comment still produce a token? **A:** Its text must survive for
  reconstruction, so the run is kept as trivia on the end-of-file token and the diagnostic is reported
  against the complete span.

## Referenced by

[[00-INDEX]]
