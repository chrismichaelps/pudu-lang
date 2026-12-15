---
type: module
path: "@root/test/Pudu/Frontend/Lexer/QuotedSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, lexer, string]
aliases: [Quoted Spec]
---

# Quoted Spec

## Purpose and interface

Tests for the quoted-literal scanner, covering string and character literals. The spec checks that:

- admitted escapes decode to the expected value, including Unicode escapes, interpolation braces, and
  a character literal holding one scalar value
- each invalid form yields one invalid token with an exact diagnostic code and message: bad Unicode
  escapes, unknown escapes, empty or multi-scalar character literals, an unclosed or stray interpolation
- a single-quoted string gets help pointing at double quotes, and an empty single-quoted literal gets
  help explaining the two forms
- an unterminated string stops at the end of its line, and scanning resumes on the next line
- a very long quoted literal scans exactly, and an unquoted name is not matched as a quoted literal

Each case also checks that the tokens reconstruct the original input byte for byte.

Exports `quotedProperties`.

## Grill Log

- **Q:** Why does an unterminated string end at the newline rather than the end of the file?
  **A:** A missing quote then costs one diagnostic on one line, and the following lines still lex and
  report their own problems.
- **Q:** Why does each invalid case also require exact reconstruction? **A:** An invalid token still
  carries its text, so the formatter and later passes can rely on the original input being recoverable
  even after an error.

## Referenced by

[[00-INDEX]]
