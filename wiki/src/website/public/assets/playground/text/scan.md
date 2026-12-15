---
type: module
path: "@root/website/public/assets/playground/text/scan.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, text]
aliases: [Playground Text Scan]
---

# Playground Text Scan

## Purpose and interface

Small readings of the text around the caret. They decide whether a question is worth asking the language server, never what the answer is.

- `wordBefore`, `wordAfter`, `isName`, `isNameCharacter`: the name characters around the caret.
- `inCommentOrString(text, offset)`: whether the offset is inside a line comment or string on its line.
- `wantsCompletion(text, caret, explicit, trigger)`: whether completion is worth asking for.
- `opensNameList` and `inImportSelection`: whether the caret is inside a list of names in an import or record literal.
- `openCallAt(text, caret)`: where the call the caret is inside opens, on the caret's line.
- `subsequenceMarks(label, typed)`: the ranges of a label that spell the typed letters in order.
- `changedSpan(before, after)`: the common prefix, the old end of the changed span, and the length change.

## Algorithm

Patterns test the text before the caret. A member access is completed unless the text before the dot is a number. A name written after
a declaring word (such as `let` or `fn`) is a new name and is not completed. After `import` or `case` a name is chosen from the server's
knowledge, so completion is asked there even when typing is not a name character. Enclosing braces are searched back a fixed distance.

## Negative Logic (Prohibited Paths)

- These readings never classify a name's meaning; they only choose when to ask.
- A string that is not closed on its line is treated as still open at the caret.

## Grill Log

- **Q:** Why are the patterns read from the text before the caret and not parsed? **A:** A question is asked on every keystroke; a full parse of the
  program would cost more than deciding whether to ask.
- **Q:** Why is a name after `fn` or `let` not completed? **A:** The reader is naming something new, and the server has nothing to offer for a name
  that does not exist yet.

## Referenced by

website/public/assets/playground/lsp/completion · website/public/assets/playground/lsp/completion-rank
