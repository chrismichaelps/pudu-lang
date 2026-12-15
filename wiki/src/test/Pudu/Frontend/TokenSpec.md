---
type: module
path: "@root/test/Pudu/Frontend/TokenSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, token]
aliases: [Token Spec]
---

# Token Spec

## Purpose and interface

Tests for the token vocabulary. The spec checks that:

- the keyword vocabulary is exactly the listed words, with no duplicates, and each keyword maps back to its text
- the symbol vocabulary is exactly the listed symbols, with no duplicates, and each symbol maps back to its text;
  longer symbols such as `..=`, `=>`, and `<<` are distinct from their prefixes
- the trivia vocabulary is whitespace, line comment, block comment, and documentation comment
- lookup of unknown or near-miss text (wrong case, trailing space, empty text, underscore, semicolon, triple dot)
  returns nothing
- a token rebuilds its source text from its leading trivia and its lexeme, for each kind of token, and a line
  comment, whitespace, and a block comment keep their spans
- an end-of-file token can own trailing whitespace and still rebuild the source

Exports `tokenProperties`.

## Grill Log

- **Q:** Why is the vocabulary compared against a written list rather than generated from the enumeration?
  **A:** Generating the list from the enumeration would pass if a word were added to the type and also to the
  list by accident. A written list makes every change to the language's vocabulary an explicit, reviewable edit.
- **Q:** Why is `with` tested separately from the rest of the keywords? **A:** It is the keyword most used
  for template and record updates, and the lookup of a single known keyword is the simplest end-to-end check
  that the text maps to the constructor.

## Referenced by

[[00-INDEX]]
