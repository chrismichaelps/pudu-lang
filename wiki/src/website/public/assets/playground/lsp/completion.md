---
type: module
path: "@root/website/public/assets/playground/lsp/completion.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, lsp]
aliases: [Playground Completion]
---

# Playground Completion

## Purpose and interface

- `createCompletion({ editor, session })`: returns `request`, `handleKey`, `close`, `open`, and `typed`.

Decides when to ask for completions, which answers still apply, and accepting one. Explicit requests, typing a name character,
a dot, or a trigger character (a brace or comma that opens a list of names) lead to a question to the language server after a
short delay.

## Algorithm

A question is numbered; an answer for an older question is dropped. An answer applies only while the text before the name and
after the caret is unchanged and the typed part still fits the name rules, so typing on in the same name refilters the list
without asking again. An answer that names a replacement range (a module path) is filtered and accepted over that range. An
answer with no items is remembered for the name, so typing further in it does not ask again. Accepting inserts the new text
over the name; a function (for kinds that are callable, outside an import's selection) receives an empty argument list with the
caret placed inside it.

## Negative Logic (Prohibited Paths)

- A list is never kept open over an edit that moved the text before the name, since the answer would refer to the wrong place.
- Completion is never asked inside a comment or a string.

## Grill Log

- **Q:** Why add an empty argument list on accepting a function? **A:** The reader is about to call it; the list leaves the caret
  ready for the arguments, except in an import's selection where a function is only named.
- **Q:** Why a delay before asking? **A:** A reader typing quickly would otherwise send a question for each letter; the delay sends
  one question for the word.

## Referenced by

website/public/assets/playground/lsp/assist · website/public/assets/playground/lsp/completion-list
