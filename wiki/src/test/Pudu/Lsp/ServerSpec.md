---
type: module
path: "@root/test/Pudu/Lsp/ServerSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, lsp, server]
aliases: [Lsp Server Spec]
---

# Lsp Server Spec

## Purpose and interface

End-to-end tests for the language server's answers. Each test opens a document from text held in memory, sends a request through the server's message handler, and checks the reply. The areas covered include:

- repaired completion, where an unfinished line is completed and the cache reuses a repair for an unchanged state
- foreign declarations, where hover shows the inferred signature with the unsafe requirement and the asserted boundary, definition reaches the foreign declaration, and a local parameter that shadows a foreign name is not labelled foreign
- imported declarations, where hover answers about the declaration under the cursor and the outline lists only the file's own declarations
- formatting, where an unformatted document receives exactly one whole-document edit and a formatted one receives none
- protocol handling, where an unknown request is refused with method-not-found and notifications never receive a reply
- position conversion in UTF-16 code units, and byte-counted message framing
- multi-index tooling, where each index in a user-defined indexing expression is hovered and completion offers the bindings in scope

Exports `serverProperties`.

## Grill Log

- **Q:** Why must an unknown request receive an error reply while an unknown notification receives nothing? **A:** A client waits for an answer to every request it sends, so silence would hang it. A notification carries no identifier to answer, and replying to one would give the client a response to a request it never made.
- **Q:** Why are positions counted in UTF-16 code units? **A:** The protocol defines columns that way. Counting scalars places a cursor after an emoji one unit early and the error grows along the line, so the test pins the astral case.
- **Q:** Why is formatting one whole-document edit rather than a minimal set? **A:** The formatter only moves whitespace, so replacing the whole text cannot change the program, and the test checks the count and the resulting text.

## Referenced by

[[00-INDEX]]
