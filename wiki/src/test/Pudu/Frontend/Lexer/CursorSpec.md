---
type: module
path: "@root/test/Pudu/Frontend/Lexer/CursorSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, lexer]
aliases: [Lexer Cursor Spec]
---

# Lexer Cursor Spec

## Purpose and interface

Property tests for the lexer cursor, the position tracker the lexer advances over source text. The
spec checks that:

- consumption advances by Unicode scalar values, never past the end, and clamps negative counts to zero
- a capture returns text and span only when both marks come from the same snapshot of the same source
- token and trivia emission rejects gaps, overlaps, empty identifiers, and payloads that do not match
  their kind, and accepts valid emissions
- a lossless build of tokens and trivia reconstructs the original text exactly
- an empty cursor completes to a single end-of-file token, and an incomplete cursor refuses to complete
- diagnostics are checked against their source snapshot and sorted when the cursor completes
- consumption of generated text and of a large text clamps at the end

Exports `cursorProperties`.

## Grill Log

- **Q:** Why must a capture come from the same snapshot as the cursor that reads it? **A:** A mark from
  another source, or from an earlier position, would describe text that is not the text being read,
  so the capture returns nothing rather than a wrong slice.
- **Q:** Why are emitted tokens checked for gaps and overlaps? **A:** Each token must account for
  exactly the text between its marks. A gap would drop source text and an overlap would duplicate it,
  and the lossless reconstruction check depends on that invariant.

## Referenced by

[[00-INDEX]]
