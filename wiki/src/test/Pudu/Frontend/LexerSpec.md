---
type: module
path: "@root/test/Pudu/Frontend/LexerSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, lexer]
aliases: [Lexer Spec]
---

# Lexer Spec

## Purpose and interface

Tests for the public lexer entry point, which combines the individual scanners. The spec checks that:

- a mixed input (comments, module and function keywords, strings, ranges, and a block comment) rebuilds
  exactly from its tokens and produces no diagnostics
- an unknown character is recovered one scalar at a time, each reported with code E0099 at its own span,
  and the rebuilt text still matches the input
- for generated inputs drawn from a set of identifier, number, symbol, quote, and whitespace characters,
  the tokens rebuild the input exactly and end with exactly one end-of-file token

Exports `lexerProperties`.

## Grill Log

- **Q:** Why does an unknown character become its own invalid token? **A:** Recovery moves past one
  scalar at a time, so one stray character costs one diagnostic and the characters after it still lex.
- **Q:** Why is the reconstruction check run over generated inputs as well as a fixed one? **A:** The
  lossless guarantee is a total property over every input, and a fixed sample only covers the cases its
  author thought of.

## Referenced by

[[00-INDEX]]
