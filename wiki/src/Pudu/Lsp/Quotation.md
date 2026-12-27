---
type: module
path: "@root/src/Pudu/Lsp/Quotation.hs"
fidelity: Active
domain: "[[Compilation Artifact]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.5
depth_status: MEDIUM
tags: [module, medium, tooling, lsp]
aliases: [Lsp Quotation]
---

# LSP Quotation

## Purpose

Find the string a cursor stands in, from the text of its line alone, and write the string around an
interpolation over with spaces, so the expression inside keeps its positions. An interpolation being
written has no end quote, so the lexer answers one invalid literal and the expression has no tokens;
the place is read from the characters instead.

## Interface

```haskell
data Quotation = QuotedText | QuotedHole !Int !Int
quotationAt :: Text -> Int -> Maybe Quotation
unquoted    :: Text -> Int -> Int -> Int -> Text
```

### Governance

- The scan starts at the start of the cursor's line. A string never holds a line break, so nothing
  before the line can decide whether the cursor is inside one.
- A cursor in the text of a string, outside every hole, is `QuotedText`. A cursor inside a hole is
  `QuotedHole`, carrying the offset of the outermost opening quote and the offset where the
  innermost hole's expression starts. Plain code is `Nothing`.
- A backslash skips the scalar after it. A character literal is skipped by its width, so an
  apostrophe or brace inside it opens nothing. A line comment ends the scan.
- Braces inside a hole nest and close the hole only when balanced, so a record literal or block in
  an interpolation does not end it early.
- `unquoted` keeps the text before the outermost quote, writes the span from that quote to the
  hole's expression as spaces, keeps the expression up to the cursor at its offset, and removes what
  follows the cursor on its line. The result has the written text's offsets for everything the
  expression reads.

### Linkage

- **Requires:** [[Lsp Repair]] (`lineBounds`).
- **Consumed by:** [[Lsp Completion]], [[Repl Suggest]].

## Negative Logic (Prohibited Paths)

- Do not decide a string's place from the lexer's tokens; an unfinished interpolation has none that
  mark it.
- Do not scan text before the cursor's line for a quote.
- Do not copy an interpolation's expression into a text of its own; its positions and the names in
  scope would be lost.
- Do not offer names for a cursor in `QuotedText`.

## Grill Log

- **Q:** Read the quoted place from the tokens? **A:** No; an unfinished interpolation leaves its
  string without an end, and the lexer answers one invalid literal, so the expression inside has no
  tokens. _Rationale:_ the characters of the line still show the open quote and hole. _Rejected:_
  token-directed reads, which see nothing where the expression is being written.
- **Q:** Copy the expression into a text of its own? **A:** No; its positions and the names in scope
  would be lost. _Rationale:_ spaces over the string keep every offset of the expression, so
  resolution reads the same bindings as in the file. _Rejected:_ a separate text for the expression.

## Referenced by

[[src/Pudu/Lsp/_MOC]] · [[Lsp Completion]] · [[Repl Suggest]]
