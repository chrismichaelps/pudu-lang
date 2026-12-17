---
type: module
path: "@root/website/public/assets/playground/text/syntax.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, text, syntax]
aliases: [Playground Syntax Colouring]
---

# Playground Syntax Colouring

## Purpose and interface

- `colour(text)`: the text as escaped HTML, with a class per token.
- `escapeHtml(text)`: escapes ampersand, angle brackets, and double quote.

Painting decides colours, never meaning. Token kinds are comment, doc comment, string, escape, interpolation, number, keyword,
literal, constant, type, function, label, operator, and plain text.

## Algorithm

The text is read in one pass. Block comments nest and are closed by counting. A string never spans a line, and inside a string,
escapes and `{ ... }` interpolations are painted apart. A word is a keyword, a literal, a type (capitalised), a constant (capitalised
and all uppercase, longer than one character), or a function when the next character is an opening parenthesis. Each token is read from
a window of bounded length, since no token spans more than a line.

## Negative Logic (Prohibited Paths)

- Every piece is escaped before it is wrapped, so text can never produce markup.
- The painter never reads the program's meaning; it cannot mark a name as a type it is not.

## Grill Log

- **Q:** Why is a constant identified by its shape and not by its declaration? **A:** Painting is decided from the text alone; the server's answers
  are not needed to colour the page, so the page paints at once.
- **Q:** Why nest block comments in the count? **A:** The language allows a comment inside a comment, and an unnested count would end the comment
  early and paint the rest of the program as code.

## Referenced by

website/public/assets/playground/dom/markdown · website/public/assets/playground/editor/view
